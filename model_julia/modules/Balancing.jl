# GRAS balancing of tables in long format, ported from the GRAS part of Gekko's Optimize.cs, cf.
# (https://github.com/thomsen67/GekkoTimeseries, Optimize.cs, particularly the GRAS() method).
# The Gekko C# version has been tested a lot, and has quite a lot of unit test cases (https://github.com/thomsen67/GekkoTimeseries, /UnitTests/UnitTest1.cs, see _Test_Balance{i}(), {i} = 1, 2, ...)
# The C# version has been deliberately reworked into using only long arrays as input, and the Julia port is therefore straightforward.
# The Gekko/C# version has since 2025 been used for balancing input output matrices on the Danish MAKRO model, and the hope is that further
# developments in the C# or Julia version can benefit both. Among other things, the C# version offers this:
# + GRAS handles negative cells consistently, and the algorithm here can be applied to any dimensionality (not only 2D balancing).
# + Handles sparseness of data natively (cells can just be omitted), and will warn about missing values in existing cells
# + Supports full or partial exogenization (removing a cell fully/partially before solving, and adding it back afterwards)
# + Supports weights on cells, affecting their "stiffness".
# + Supports linear restrictions on cells (in addition to the normal restrictions on totals).
# + Handles totals that are 0 (the 0 is propagated to the cells).
# + Has tests for blocks/partitions that are independent but where the block's totals are inconsistent.
# + Can handle balancing of serveral periods at once if needed (intra-period linear restrictions).
# + Has been used since 2025 to balance input output matrices on both the Danish ADAM and MAKRO models
# + Emulates a Statistics Denmark Gauss version of GRAS precisely, used by Statistics Denmark to balance large Danish input output matrices (117 sectors)
# + Emulates a Statistics Denmark Python version of GRAS precicely, too.
# + Has been tested against the "true" entropy measure function, using a n-dimensional nonlinear solver to find the lowest entropy state.
#   This has been tested including both negative cells, exogenized cells, weighted cells, and cell restrictions. 
#   The GRAS version and the "true" entropy measure function agree 100% on results.
# + Quite a lot of edge cases have been tested. Some tests from the literature/articles have been tested, too.

module Balancing

using Printf

export EGrasStatus,
  OptimizeGRASOptions,
  OptimizeGRASInfo,
  OptimizeGRASInput1,
  OptimizeGRASInput2,
  OptimizeGRASConstraints1,
  OptimizeGRASConstraints2,
  OptimizeGRASOutput,
  gras,
  balance_from_csv,
  read_input1,
  read_input2,
  read_constraints1,
  read_constraints2,
  write_output,
  avg_newton_steps,
  newton_text

# ============================================================================
# Status, options and info
# ============================================================================

"""Outcome of a GRAS step or run. Use as EGrasStatus.Ok etc.; the type is EGrasStatus.T."""
module EGrasStatus
@enum T begin
  Ok
  Infeasible          # a constraint has no terms with the same sign as its target, so it can never be met
  Diverged            # cells have grown to infinity (or NaN), so the constraints cannot all be met without changing signs
  InconsistentBlocks  # the sum constraints fall into independent blocks whose targets do not add up to the same
end
end

"""Options for gras()."""
Base.@kwdef mutable struct OptimizeGRASOptions
  iter_min::Int = 0                                    # minimum number of passes before convergence is accepted
  iter_max::Int = 10000                                # maximum number of passes; if not converged by then, info.iterations = -1
  tol::Float64 = 0.0001                                # absolute tolerance for the gaps (sum - target) of all constraints
  dim_labels::Union{Nothing,Vector{String}} = nothing  # names of dim1, dim2, ... in messages, e.g. ["row", "col"]
end

"""Outcome and statistics of a gras() run, returned as output.info. The step functions set the status and Newton counters."""
Base.@kwdef mutable struct OptimizeGRASInfo
  iterations::Int = -1                                 # passes until convergence (error < tol), -1 if not converged
  error_cheap::Float64 = NaN                           # largest gap seen in the last pass, before each step (cheap pre-test)
  error::Float64 = NaN                                 # largest gap of the final cells (exo parts included), constraints as given
  worst::Int = 0                                       # constraint that failed, otherwise the one with the largest gap. 0: none
  status::EGrasStatus.T = EGrasStatus.Ok
  block_problems::Union{Nothing,String} = nothing      # if status = InconsistentBlocks: the blocks whose totals do not match
  worst_name::Union{Nothing,String} = nothing          # name of constraint 'worst', e.g. "row 'a'"
  worst_target::Float64 = NaN
  worst_sum::Float64 = NaN

  # Newton statistics (only constraints whose cells have different sizes |coefficient| / weight use Newton)
  newton_solves::Int = 0                               # constraint steps solved with Newton
  newton_steps::Int = 0                                # Newton steps in these (bisection steps included)
  newton_max_steps::Int = 0                            # largest number of Newton steps in one solve
  newton_unsolved::Int = 0                             # solves that stopped without reaching the tolerance
end

avg_newton_steps(info::OptimizeGRASInfo) = info.newton_solves == 0 ? 0.0 : info.newton_steps / info.newton_solves

"""Report text, e.g. " (avg. Newton steps: 2.7 in 1234 solves, max 6)". Empty if Newton was not used."""
function newton_text(info::OptimizeGRASInfo)
  info.newton_solves == 0 && return ""
  avg = @sprintf("%.1f", avg_newton_steps(info))
  s = " (avg. Newton steps: $avg in $(info.newton_solves) solve$(plural(info.newton_solves)), max $(info.newton_max_steps)"
  if info.newton_unsolved > 0
    s = "$s, $(info.newton_unsolved) not solved within tolerance"
  end
  return "$s)"
end

"""One linear constraint: sum over n of coefficients[n] * x[cells[n]] = target. Totals have all coefficients = 1."""
mutable struct OptimizeConstraint
  name::String                   # for messages, e.g. "row 'a'"
  cells::Vector{Int}             # cell numbers, in the order of input1
  coefficients::Vector{Float64}
  target::Float64
  dim::Int                       # totals: the dimension (1 = dim1 = row sums, ...). 0 for the extra constraints
end
OptimizeConstraint() = OptimizeConstraint("", Int[], Float64[], 0.0, 0)

plural(n) = n == 1 ? "" : "s"
format_g8(d::Float64) = @sprintf("%.8g", d)

# ============================================================================
# Tables (the csv files in long format, one vector per column)
# ============================================================================

"""input1 (dim1,dim2,...,value,weight,exo): the existing cells. A cell that is not here is a structural 0."""
Base.@kwdef mutable struct OptimizeGRASInput1
  dims::Union{Nothing,Vector{Vector{String}}} = nothing   # dims[1] is the column dim1, dims[2] is dim2, ...
  value::Union{Nothing,Vector{Float64}} = nothing         # the prior of each cell
  weight::Union{Nothing,Vector{Float64}} = nothing        # > 0 (1 = default). nothing: all weights are 1
  exo::Union{Nothing,Vector{Float64}} = nothing           # between 0 and 1 (0 = default). nothing: nothing is exogenized
end

"""input2 (dim,element,value): the cells whose element in dimension dim is 'element' sum to 'value'. Taken in this order."""
Base.@kwdef mutable struct OptimizeGRASInput2
  dim::Union{Nothing,Vector{Int}} = nothing               # 1 for dim1, 2 for dim2, ... (written as dim1, dim2, ... in the csv file)
  element::Union{Nothing,Vector{String}} = nothing
  value::Union{Nothing,Vector{Float64}} = nothing         # the target
end

"""constraints1 (constraint,dim1,dim2,...,coef): the terms of the extra constraints. Repeated cells add up their coefficients."""
Base.@kwdef mutable struct OptimizeGRASConstraints1
  constraint::Union{Nothing,Vector{String}} = nothing     # name of the constraint the term belongs to
  dims::Union{Nothing,Vector{Vector{String}}} = nothing   # the cell, as in input1
  coef::Union{Nothing,Vector{Float64}} = nothing          # nothing: all coefficients are 1
end

"""constraints2 (constraint,value): the targets of the extra constraints. A missing target is 0."""
Base.@kwdef mutable struct OptimizeGRASConstraints2
  constraint::Union{Nothing,Vector{String}} = nothing
  value::Union{Nothing,Vector{Float64}} = nothing
end

"""output (dim1,dim2,...,value): the balanced cells, in the order of input1."""
Base.@kwdef mutable struct OptimizeGRASOutput
  dims::Union{Nothing,Vector{Vector{String}}} = nothing   # the same vectors as in input1 (not copied)
  value::Union{Nothing,Vector{Float64}} = nothing
  info::Union{Nothing,OptimizeGRASInfo} = nothing         # status, iterations, error, Newton statistics (not part of output.csv)
end

# ============================================================================
# GRAS
# ============================================================================

"""
GRAS on the long tables: cells (input1), totals (input2) and extra constraints (constraints1 terms, constraints2 targets).
The names become cell numbers once, in gras_constraints_from_tables(). Constraints whose cells have different sizes
|coefficient| / weight get the exact step from a 1-dimensional Newton solver, see gras_precise_step(). The exogenous parts
of the cells are subtracted before solving and added back after.
"""
function gras(
  input1::OptimizeGRASInput1,
  input2::Union{Nothing,OptimizeGRASInput2}=nothing,
  constraints1::Union{Nothing,OptimizeGRASConstraints1}=nothing,
  constraints2::Union{Nothing,OptimizeGRASConstraints2}=nothing,
  options::Union{Nothing,OptimizeGRASOptions}=nothing,
)::OptimizeGRASOutput
  options = options === nothing ? OptimizeGRASOptions() : options
  info = OptimizeGRASInfo()

  # Setup, once. Nothing given is changed.
  constraints = gras_constraints_from_tables(input1, input2, constraints1, constraints2, options)
  weights = gras_check_weights(input1.weight, length(input1.value))    # nothing if there are no weights (or all are 1)
  exo = gras_check_exo(input1.exo, length(input1.value))               # nothing if nothing is exogenized
  exo_part = gras_exo_part(input1.value, exo)                          # exo * x0, held fixed
  x = gras_free_part(input1.value, exo_part)                           # x0 - exo_part. exo_part is added back at the end!
  constraints_without_exo = gras_constraints_without_exo(constraints, exo, exo_part)

  # Independent blocks whose totals do not match in the start values: no point in iterating.
  info.block_problems = gras_check_blocks(x, constraints_without_exo, options)
  if info.block_problems !== nothing
    info.status = EGrasStatus.InconsistentBlocks
  end

  # The following is the GRAS iterations (constraints are totals' constraints in each dimension + any extra constraints between cells)
  for iter in 0:(options.iter_max - 1)   # from 0, so iter >= iter_min and iterations = iter + 1 match the C#
    info.status == EGrasStatus.Ok || break
    error_cheap = 0.0
    for c in eachindex(constraints_without_exo)
      gap = gras_scale_constraint(x, constraints_without_exo[c], weights, options, info)   # changes x and info
      if info.status != EGrasStatus.Ok
        info.worst = c
        break
      end
      error_cheap = max(error_cheap, abs(gap))
    end
    info.error_cheap = error_cheap
    info.status != EGrasStatus.Ok && break
    if error_cheap < options.tol && iter >= options.iter_min
      # The cheap test passed. Now the real test: the gaps after the pass, in the constraints as given, exo parts included.
      gaps_now = gras_gaps(x, exo_part, constraints)
      largest_now = gras_arg_max(gaps_now)
      info.error = largest_now == 0 ? 0.0 : gaps_now[largest_now]
      if info.error < options.tol
        info.iterations = iter + 1
        break
      end
    end
  end

  if info.iterations == -1 && info.status == EGrasStatus.Ok
    # Not converged: zero targets may have set cells to 0, which can split a block into blocks whose totals do not match.
    info.block_problems = gras_check_blocks(x, constraints_without_exo, options)
    if info.block_problems !== nothing
      info.status = EGrasStatus.InconsistentBlocks
    end
  end

  if exo_part !== nothing
    x .+= exo_part
  end

  gaps = gras_gaps(x, nothing, constraints)
  largest = gras_arg_max(gaps)
  info.error = largest == 0 ? 0.0 : gaps[largest]
  if info.status == EGrasStatus.Ok || info.status == EGrasStatus.InconsistentBlocks
    info.worst = largest
  end
  if 1 <= info.worst <= length(constraints)
    bad = constraints[info.worst]
    info.worst_name = bad.name
    info.worst_target = bad.target
    info.worst_sum = gras_sum(x, bad)
  end

  return OptimizeGRASOutput(dims=input1.dims, value=x, info=info)
end

"""The weights (all > 0), or nothing if there are none or all are 1 (then sum constraints skip the size check)."""
function gras_check_weights(weights::Union{Nothing,Vector{Float64}}, n::Int)
  weights === nothing && return nothing
  length(weights) != n && error("#weights: expected one weight per cell ($n), got $(length(weights))")
  for w in weights
    (!isfinite(w) || w <= 0.0) && error("#weights: a weight must be > 0 (and not missing or infinite), got $w")
  end
  return all(==(1.0), weights) ? nothing : weights
end

"""The exogenization factors (between 0 and 1), or nothing if there are none or all are 0."""
function gras_check_exo(exo::Union{Nothing,Vector{Float64}}, n::Int)
  exo === nothing && return nothing
  length(exo) != n && error("#exo: expected one factor per cell ($n), got $(length(exo))")
  for e in exo
    (!isfinite(e) || e < 0.0 || e > 1.0) && error("#exo factor must be between 0 and 1, got $e")
  end
  return all(==(0.0), exo) ? nothing : exo
end

"""The part of each cell that is held fixed, exo * x0. nothing if exo is nothing."""
function gras_exo_part(x0::Vector{Float64}, exo::Union{Nothing,Vector{Float64}})
  exo === nothing && return nothing
  return [exo[k] != 0.0 ? exo[k] * x0[k] : 0.0 for k in eachindex(x0)]
end

"""The part of each cell that is balanced, x0 - exo_part (0 for a fully exogenized cell). Always a new vector."""
gras_free_part(x0::Vector{Float64}, exo_part::Union{Nothing,Vector{Float64}}) = exo_part === nothing ? copy(x0) : x0 .- exo_part

"""The constraints with the fixed parts subtracted from the targets and without the fully exogenized cells."""
function gras_constraints_without_exo(
  constraints::Vector{OptimizeConstraint},
  exo::Union{Nothing,Vector{Float64}},
  exo_part::Union{Nothing,Vector{Float64}},
)
  exo_part === nothing && return constraints
  constraints_without_exo = OptimizeConstraint[]
  for constraint in constraints
    constraint_without_exo = OptimizeConstraint(constraint.name, Int[], Float64[], constraint.target, constraint.dim)
    for n in eachindex(constraint.cells)
      k = constraint.cells[n]
      constraint_without_exo.target -= constraint.coefficients[n] * exo_part[k]   # exo_part is 0 for other cells
      exo[k] == 1.0 && continue   # fully exogenized
      push!(constraint_without_exo.cells, k)
      push!(constraint_without_exo.coefficients, constraint.coefficients[n])
    end
    push!(constraints_without_exo, constraint_without_exo)
  end
  return constraints_without_exo
end

const key_separator = "\x1f"   # separates the elements of a cell in the internal keys (cannot be part of a name)

"""
Check the tables and turn them into linear constraints on the cell numbers: first the totals (input2, dim = 1, 2, ...),
then the extra constraints (dim = 0), in order of first appearance.
"""
function gras_constraints_from_tables(
  input1::OptimizeGRASInput1,
  input2::Union{Nothing,OptimizeGRASInput2},
  constraints1::Union{Nothing,OptimizeGRASConstraints1},
  constraints2::Union{Nothing,OptimizeGRASConstraints2},
  options::OptimizeGRASOptions,
)
  # ---- input1: the cells ----
  input1.value === nothing && error("GRAS: input1 (the cells) is missing")
  (input1.dims === nothing || isempty(input1.dims)) && error("GRAS: input1 needs at least one dimension (dim1)")
  n = length(input1.value)
  n_dims = length(input1.dims)
  for d in 1:n_dims
    length(input1.dims[d]) != n && error("GRAS: input1 dim$d must have one element per cell ($n)")
  end
  index = Dict{String,Int}()                     # cell key --> cell number
  elements = [Set{String}() for _ in 1:n_dims]   # elements seen per dimension, to catch typos in constraints1
  for k in 1:n
    for d in 1:n_dims
      push!(elements[d], lowercase(input1.dims[d][k]))
    end
    key = gras_key(input1.dims, k)
    haskey(index, key) && error("GRAS: input1 has the cell $(gras_cell_text(input1.dims, k)) more than once")
    index[key] = k
    !isfinite(input1.value[k]) && error("GRAS: input1 cell $(gras_cell_text(input1.dims, k)) has a missing value")
  end

  # ---- input2: the totals, as sum constraints ----
  constraints = OptimizeConstraint[]
  sums = Dict{String,OptimizeConstraint}()   # dimension + element --> sum constraint
  has_sums = falses(n_dims)
  if input2 !== nothing
    (input2.dim === nothing || input2.element === nothing || input2.value === nothing) &&
      error("GRAS: input2 (the totals) needs dim, element and value")
    m = length(input2.value)
    (length(input2.dim) != m || length(input2.element) != m) && error("GRAS: input2 dim, element and value must have the same length")
    for r in 1:m
      d = input2.dim[r]
      if d < 1 || d > n_dims
        error("GRAS: input2 has a total for dim$d, but input1 has $(n_dims == 1 ? "only dim1" : "dim1 to dim$n_dims")")
      end
      element = input2.element[r]
      id = lowercase(string(d, key_separator, element))
      label = gras_label(options, d)
      haskey(sums, id) && error("GRAS: input2 has the total for $label '$element' more than once")
      !isfinite(input2.value[r]) && error("GRAS: input2 total for $label '$element' is missing")
      constraint = OptimizeConstraint("$label '$element'", Int[], Float64[], input2.value[r], d)   # e.g. "row 'a'"
      sums[id] = constraint
      push!(constraints, constraint)
      has_sums[d] = true
      push!(elements[d], lowercase(element))
    end
    # Each cell goes into the total of its element, in each dimension that has totals.
    for k in 1:n, d in 1:n_dims
      has_sums[d] || continue
      constraint = get(sums, lowercase(string(d, key_separator, input1.dims[d][k])), nothing)
      if constraint === nothing
        cell = gras_cell_text(input1.dims, k)
        error("GRAS: input2 has no total for $(gras_label(options, d)) '$(input1.dims[d][k])' (used by the cell $cell)")
      end
      push!(constraint.cells, k)
      push!(constraint.coefficients, 1.0)
    end
  end

  # ---- constraints1 and constraints2: the extra constraints ----
  if constraints1 !== nothing
    (constraints1.constraint === nothing || constraints1.dims === nothing) &&
      error("GRAS: constraints1 (the terms) needs constraint and dim1, dim2, ...")
    m = length(constraints1.constraint)
    length(constraints1.dims) != n_dims &&
      error("GRAS: constraints1 has $(length(constraints1.dims)) dimension$(plural(length(constraints1.dims))), input1 has $n_dims")
    for d in 1:n_dims
      length(constraints1.dims[d]) != m && error("GRAS: constraints1 dim$d must have one element per term ($m)")
    end
    (constraints1.coef !== nothing && length(constraints1.coef) != m) && error("GRAS: constraints1 coef must have one value per term ($m)")
    names = String[]                               # in order of first appearance
    terms = Dict{String,Dict{Int,Float64}}()       # name --> (cell number --> coefficient)
    for r in 1:m
      name = constraints1.constraint[r]
      coefficients = get!(terms, lowercase(name)) do
        push!(names, name)
        Dict{Int,Float64}()
      end
      for d in 1:n_dims
        e = constraints1.dims[d][r]
        lowercase(e) in elements[d] || error("GRAS: constraints1, constraint '$name': unknown $(gras_label(options, d)) '$e'")
      end
      coef = constraints1.coef === nothing ? 1.0 : constraints1.coef[r]
      if !isfinite(coef)
        error("GRAS: constraints1, constraint '$name': missing coefficient for the cell $(gras_cell_text(constraints1.dims, r))")
      end
      k = get(index, gras_key(constraints1.dims, r), 0)
      k == 0 && continue   # a non-existing cell is 0 and stays 0
      coefficients[k] = get(coefficients, k, 0.0) + coef
    end

    targets = Dict{String,Float64}()
    if constraints2 !== nothing
      if constraints2.constraint === nothing || constraints2.value === nothing ||
          length(constraints2.constraint) != length(constraints2.value)
        error("GRAS: constraints2 (the targets) needs constraint and value, with the same length")
      end
      for (name, value) in zip(constraints2.constraint, constraints2.value)
        haskey(terms, lowercase(name)) || error("GRAS: constraints2 has a target for the constraint '$name', which is not in constraints1")
        haskey(targets, lowercase(name)) && error("GRAS: constraints2 has the target for the constraint '$name' more than once")
        !isfinite(value) && error("GRAS: constraints2, the target for the constraint '$name' is missing")
        targets[lowercase(name)] = value
      end
    end

    for name in names
      constraint = OptimizeConstraint("constraint '$name'", Int[], Float64[], get(targets, lowercase(name), 0.0), 0)
      for (k, coef) in terms[lowercase(name)]
        coef == 0.0 && continue   # coefficient 0: the cell is not part of the constraint
        push!(constraint.cells, k)
        push!(constraint.coefficients, coef)
      end
      push!(constraints, constraint)
    end
  elseif constraints2 !== nothing
    error("GRAS: constraints2 (the targets) needs constraints1 (the terms)")
  end

  return constraints
end

"""Label of dimension d in messages: options.dim_labels[d] if given (e.g. "row"), else "dim1", "dim2", ..."""
function gras_label(options::Union{Nothing,OptimizeGRASOptions}, d::Int)
  if options !== nothing && options.dim_labels !== nothing && d <= length(options.dim_labels)
    return options.dim_labels[d]
  end
  return "dim$d"
end

gras_key(dims::Vector{Vector{String}}, k::Int) = lowercase(join([dims[d][k] for d in eachindex(dims)], key_separator))

gras_cell_text(dims::Vector{Vector{String}}, k::Int) = "[$(join([dims[d][k] for d in eachindex(dims)], ","))]"

# [HUMAN/TTH]: If cells are missing or are (or become) 0, there may be independent blocks/partitions. The total sums for these partitions must match,
# otherwise the problem is impossible to solve (like in the 2d case when the sums of rowtotals and coltotals do not match).
# Perhaps such problems are rare in practice? Without the check, GRAS would still return with an error: it is just that with
# this check, the error message is better.
"""Find the blocks of totals linked by non-zero cells (union-find). Return a description of inconsistent blocks, or nothing."""
function gras_check_blocks(x::Vector{Float64}, constraints::Vector{OptimizeConstraint}, options::OptimizeGRASOptions)
  tol = options.tol
  n = length(constraints)
  parent = collect(1:n)
  function find_root(node)
    while parent[node] != node
      parent[node] = parent[parent[node]]   # path halving
      node = parent[node]
    end
    return node
  end

  first_seen = zeros(Int, length(x))   # for each cell: the first sum constraint it was seen in (0: none yet)
  for c in 1:n
    constraints[c].dim == 0 && continue   # extra constraints are not part of the blocks
    for k in constraints[c].cells
      x[k] == 0.0 && continue   # a zero cell links nothing
      if first_seen[k] == 0
        first_seen[k] = c
      else
        parent[find_root(c)] = find_root(first_seen[k])   # the cell links its row and its col (and so on)
      end
    end
  end

  # Per block: the sum of the targets in each dimension, and the names of its sum constraints.
  roots = Int[]   # in order of first appearance, so that messages are stable
  sums = Dict{Int,Dict{Int,Float64}}()
  names = Dict{Int,Vector{String}}()
  dim_labels = Dict{Int,String}()
  for c in 1:n
    constraint = constraints[c]
    constraint.dim == 0 && continue
    root = find_root(c)
    if !haskey(sums, root)
      push!(roots, root)
      sums[root] = Dict{Int,Float64}()
      names[root] = String[]
    end
    sums[root][constraint.dim] = get(sums[root], constraint.dim, 0.0) + constraint.target
    push!(names[root], constraint.name)
    dim_labels[constraint.dim] = gras_label(options, constraint.dim)
  end
  dims_with_totals = sort(collect(keys(dim_labels)))

  max_blocks_shown = 5
  max_names_shown = 10
  details = IOBuffer()
  bad = 0
  for root in roots
    block_sums = [get(sums[root], d, 0.0) for d in dims_with_totals]   # 0 if the block has no totals in a dimension
    block_names = names[root]
    maximum(block_sums) - minimum(block_sums) <= tol * length(block_names) && continue
    bad += 1
    bad > max_blocks_shown && continue
    parts = ["$(dim_labels[d]) targets sum to $(format_g8(s))" for (d, s) in zip(dims_with_totals, block_sums)]
    shown = join(block_names[1:min(max_names_shown, end)], ", ")
    more = length(block_names) > max_names_shown ? ", ... ($(length(block_names)) in all)" : ""
    print(details, " Block with $shown$more: $(join(parts, ", ")).")
  end
  bad == 0 && return nothing
  limit = bad > max_blocks_shown ? " (Only the first $max_blocks_shown are shown.)" : ""
  return string(
    "the rows/cols fall into $(length(roots)) independent block$(plural(length(roots))) (linked through non-zero cells), ",
    "and in $bad of them the row and col targets do not add up to the same, so there is no solution.",
    String(take!(details)),
    limit,
  )
end

"""
One GRAS step for one constraint (cells scaled in place). Return the gap (sum - target) before the step, and set
info.status: Infeasible if no term has the target's sign, Diverged on overflow. The step is done in the orientation where
the target is >= 0, so flipping the signs of all cells and targets gives the same result with signs flipped.
"""
function gras_scale_constraint(
  x::Vector{Float64},
  constraint::OptimizeConstraint,
  weights::Union{Nothing,Vector{Float64}},
  options::OptimizeGRASOptions,
  info::OptimizeGRASInfo,
)
  tol = options.tol
  positive_sum = 0.0   # sum of positive terms (coefficient * cell)
  negative_sum = 0.0   # sum of abs(negative terms)
  for n in eachindex(constraint.cells)
    term = constraint.coefficients[n] * x[constraint.cells[n]]
    if term > 0.0
      positive_sum += term
    else
      negative_sum -= term
    end
  end
  gap = positive_sum - negative_sum - constraint.target
  info.status = EGrasStatus.Ok
  if !isfinite(gap)
    info.status = EGrasStatus.Diverged
    return gap
  end
  if (positive_sum == 0.0 && constraint.target > tol) || (negative_sum == 0.0 && constraint.target < -tol)
    info.status = EGrasStatus.Infeasible
    return gap
  end
  positive_sum + negative_sum == 0.0 && return gap   # nothing to scale

  # Flip if target < 0. For target = 0, flip if positive_sum < negative_sum (if they are equal, f = 1 anyway).
  flip = constraint.target < 0.0 || (constraint.target == 0.0 && positive_sum < negative_sum)
  same = flip ? negative_sum : positive_sum       # sum of abs(terms) with the target's sign
  opposite = flip ? positive_sum : negative_sum   # sum of abs(terms) with the opposite sign
  f = gras_factor(same, opposite, abs(constraint.target))

  if f > 0.0 && isfinite(f) && gras_precise_needed(constraint, weights)
    # Sizes |coefficient| / weight differ, so f is not the exact step. (f = 0 or Inf just sets cells to 0 either way.)
    gras_precise_step(x, constraint, weights, flip, abs(constraint.target), f, options, info)
    return gap
  end

  for n in eachindex(constraint.cells)
    k = constraint.cells[n]
    term = flip ? -constraint.coefficients[n] * x[k] : constraint.coefficients[n] * x[k]
    if term > 0.0
      x[k] *= f   # same sign as the target
    elseif term < 0.0
      x[k] /= f   # opposite sign. Zeros are not touched
    end
  end
  return gap
end

"""
The factor f > 0 with f * same - opposite / f = target, for target >= 0. Written with the ratios target / same and
opposite / same, so that very small or large cells do not underflow or overflow. f = Inf sets the opposite terms to 0.
"""
function gras_factor(same::Float64, opposite::Float64, target::Float64)
  (target == 0.0 && same == opposite) && return 1.0   # exactly 1, so that both orientations give the same result
  if same > 0.0
    t = target / same
    o = opposite / same
    return (t + sqrt(t * t + 4.0 * o)) / 2.0
  end
  opposite > 0.0 && return Inf
  return 1.0   # no non-zero terms
end

"""Sum of coefficient * cell for a constraint."""
gras_sum(x::Vector{Float64}, constraint::OptimizeConstraint) =
  sum((constraint.coefficients[n] * x[constraint.cells[n]] for n in eachindex(constraint.cells)); init=0.0)

"""abs(sum - target) for each constraint, for the cells x + exo_part (exo_part may be nothing)."""
function gras_gaps(x::Vector{Float64}, exo_part::Union{Nothing,Vector{Float64}}, constraints::Vector{OptimizeConstraint})
  gaps = zeros(length(constraints))
  for (c, constraint) in enumerate(constraints)
    total = 0.0
    for n in eachindex(constraint.cells)
      k = constraint.cells[n]
      total += constraint.coefficients[n] * (exo_part === nothing ? x[k] : x[k] + exo_part[k])
    end
    gaps[c] = abs(total - constraint.target)
  end
  return gaps
end

"""Index of the largest value (a NaN or Inf counts as the largest), or 0 if v is empty."""
function gras_arg_max(v::Vector{Float64})
  largest = 0
  for i in eachindex(v)
    !isfinite(v[i]) && return i
    if largest == 0 || v[i] > v[largest]
      largest = i
    end
  end
  return largest
end

# ============================================================================
# Newton solver
# ============================================================================

# [HUMAN/TTH]: For GRAS, this introduces a solver for the rows/cols in case we have constraints that are dissimilar in absolute size
# (or cells with different weights).
# It involves a Newton step, which is ok in itself, and has been tested a lot (typically 0 to max 3 iterations even though max is 100)
# In normal cases like c11*f + c12*f - c13/f = tot, the f's solve as a quadratic. When the constraints are not simple additive
# like here, exponents of f must be used to be 100% correct, like ...*f^(0.342). That is what the solver handles. But the solver
# is 1-dimensional, so no crazy solving and inverting etc. here.
# These methods are only called for constraints whose sizes differ or for weights, so plain row/col sums without weights never get here.

"""Size (exponent) of a cell in a constraint: |coefficient| / weight. Without weights the weight is 1."""
function gras_size(constraint::OptimizeConstraint, n::Int, weights::Union{Nothing,Vector{Float64}})
  size = abs(constraint.coefficients[n])
  return weights === nothing ? size : size / weights[constraint.cells[n]]
end

# [HUMAN/TTH]: Does not depend on cells, could in principle be computed before looping. But will typically return fast anyway.
"""True if the cells of the constraint have different sizes, so that the closed-form factor is not the exact step."""
function gras_precise_needed(constraint::OptimizeConstraint, weights::Union{Nothing,Vector{Float64}})
  (weights === nothing && constraint.dim >= 1) && return false   # totals without weights: all sizes are 1
  length(constraint.cells) < 2 && return false
  size1 = gras_size(constraint, 1, weights)
  return any(gras_size(constraint, n, weights) != size1 for n in 2:length(constraint.cells))
end

"""
Exact minimum-entropy step for one constraint with different sizes (cells scaled in place). Cells move by
exp(+/- size * lambda); lambda is found by safeguarded Newton so that |sum - target| < tol. target is abs(target), flip
gives the orientation, and the closed-form factor f gives the starting guess.
"""
function gras_precise_step(
  x::Vector{Float64},
  constraint::OptimizeConstraint,
  weights::Union{Nothing,Vector{Float64}},
  flip::Bool,
  target::Float64,
  f::Float64,
  options::OptimizeGRASOptions,
  info::OptimizeGRASInfo,
)
  # [HUMAN/TTH]: This actually seems robust. Analytical derivatives are used, there are bounds, bisection may be used.
  tol = options.tol
  max_newton_iterations = 100
  # Starting guess: lambda as if all cells had their average size (weighted by abs(term)), so the cells move as with f.
  abs_sum = 0.0
  size_sum = 0.0
  max_size = 0.0   # largest size with a non-zero term
  for n in eachindex(constraint.cells)
    term = abs(constraint.coefficients[n] * x[constraint.cells[n]])
    term == 0.0 && continue
    size = gras_size(constraint, n, weights)
    abs_sum += term
    size_sum += term * size
    max_size = max(max_size, size)
  end
  lambda = log(f) * abs_sum / size_sum
  max_step = 1.0 / max_size   # no cell changes by more than a factor e in one Newton step

  # The sum increases with lambda, so [lo, hi] brackets the solution. A Newton step outside the bracket bisects instead.
  lo = -Inf
  hi = Inf
  steps = 0
  solved = false
  for _ in 1:max_newton_iterations
    sd = gras_precise_sum(x, constraint, weights, flip, lambda)
    h = sd.sum - target
    isnan(h) && break   # the cells are NaN already: the outer loop reports it as diverged
    if abs(h) < tol
      solved = true
      break
    end
    if h < 0.0
      lo = lambda
    else
      hi = lambda
    end
    step = -h / sd.derivative
    if isnan(step)
      step = h > 0.0 ? -max_step : max_step   # the sum overflowed: step back
    end
    step = clamp(step, -max_step, max_step)
    next = lambda + step
    lambda = next > lo && next < hi ? next : 0.5 * (lo + hi)
    steps += 1
  end

  # Not solving within tol is not an error in itself: the outer loop takes another pass.
  info.newton_solves += 1
  info.newton_steps += steps
  info.newton_max_steps = max(info.newton_max_steps, steps)
  if !solved
    info.newton_unsolved += 1
  end

  for n in eachindex(constraint.cells)
    k = constraint.cells[n]
    term = flip ? -constraint.coefficients[n] * x[k] : constraint.coefficients[n] * x[k]
    size = gras_size(constraint, n, weights)
    if term > 0.0
      x[k] *= exp(size * lambda)    # same sign as the target
    elseif term < 0.0
      x[k] *= exp(-size * lambda)   # opposite sign. Zeros are not touched
    end
  end
  return nothing
end

"""Sum of the (orientation-flipped) terms if the cells were scaled with lambda, and its derivative (always > 0)."""
function gras_precise_sum(
  x::Vector{Float64},
  constraint::OptimizeConstraint,
  weights::Union{Nothing,Vector{Float64}},
  flip::Bool,
  lambda::Float64,
)
  total = 0.0
  derivative = 0.0
  for n in eachindex(constraint.cells)
    term = flip ? -constraint.coefficients[n] * x[constraint.cells[n]] : constraint.coefficients[n] * x[constraint.cells[n]]
    size = gras_size(constraint, n, weights)
    if term > 0.0
      e = term * exp(size * lambda)
      total += e
      derivative += size * e
    elseif term < 0.0
      e = term * exp(-size * lambda)   # e < 0
      total += e
      derivative -= size * e
    end
  end
  return (sum=total, derivative=derivative)
end

# ============================================================================
# Csv files
# ============================================================================

# The first line of each file is a header, and numbers use '.' as decimal separator. Names are case-insensitive.
# input1.csv: dim1,dim2,...,value, and optionally weight (empty = 1) and exo (empty = 0).
# input2.csv: dim,element,value, with dim written as dim1, dim2, ...
# constraints1.csv: constraint,dim1,dim2,...,coef ('coef' may be left out, or empty, meaning 1).
# constraints2.csv: constraint,value.
# output.csv: dim1,dim2,...,value.
# The dimension columns must be dim1, dim2, ... without gaps (in any column order). Other columns are not allowed.

"""Field separator of the csv files (',' by default). Set Balancing.separator[] = ';' for semicolon-separated files."""
const separator = Ref(',')

"""Read the files (constraints1_file and constraints2_file may be nothing), run gras(), and write output_file if given."""
function balance_from_csv(
  input1_file::String,
  input2_file::Union{Nothing,String}=nothing,
  constraints1_file::Union{Nothing,String}=nothing,
  constraints2_file::Union{Nothing,String}=nothing,
  output_file::Union{Nothing,String}=nothing,
  options::Union{Nothing,OptimizeGRASOptions}=nothing,
)::OptimizeGRASInfo
  input1 = read_input1(input1_file)
  input2 = input2_file === nothing ? nothing : read_input2(input2_file)
  constraints1 = constraints1_file === nothing ? nothing : read_constraints1(constraints1_file)
  constraints2 = constraints2_file === nothing ? nothing : read_constraints2(constraints2_file)
  output = gras(input1, input2, constraints1, constraints2, options)
  if output_file !== nothing
    write_output(output_file, output)   # written whatever the status, so check the returned info
  end
  return output.info
end

"""input1.csv: dim1,dim2,...,value, and optionally weight and exo."""
function read_input1(file::String)::OptimizeGRASInput1
  lines, header = read_table(file)
  i_dims = dim_columns(header, file)
  i_value = column(header, "value", file)
  i_weight = find_column(header, "weight")   # 0 if not there
  i_exo = find_column(header, "exo")         # 0 if not there
  check_columns(header, file, i_dims, i_value, i_weight, i_exo)
  value = [parse_number(fields[i_value], file) for fields in lines]
  has_field(fields, i) = i >= 1 && fields[i] != ""
  weight = [has_field(fields, i_weight) ? parse_number(fields[i_weight], file) : 1.0 for fields in lines]
  exo = [has_field(fields, i_exo) ? parse_number(fields[i_exo], file) : 0.0 for fields in lines]
  return OptimizeGRASInput1(
    dims=dim_arrays(lines, i_dims),
    value=value,
    weight=any(fields -> has_field(fields, i_weight), lines) ? weight : nothing,   # the values are checked in gras()
    exo=any(fields -> has_field(fields, i_exo), lines) ? exo : nothing,
  )
end

"""input2.csv: dim,element,value."""
function read_input2(file::String)::OptimizeGRASInput2
  lines, header = read_table(file)
  i_dim = column(header, "dim", file)
  i_element = column(header, "element", file)
  i_value = column(header, "value", file)
  check_columns(header, file, nothing, i_dim, i_element, i_value)
  return OptimizeGRASInput2(
    dim=[parse_dim(fields[i_dim], file) for fields in lines],
    element=[fields[i_element] for fields in lines],
    value=[parse_number(fields[i_value], file) for fields in lines],
  )
end

"""constraints1.csv: constraint,dim1,dim2,...,coef ('coef' may be left out)."""
function read_constraints1(file::String)::OptimizeGRASConstraints1
  lines, header = read_table(file)
  i_name = column(header, "constraint", file)
  i_dims = dim_columns(header, file)
  i_coef = find_column(header, "coef")   # 0 if not there: all coefficients are 1
  check_columns(header, file, i_dims, i_name, i_coef)
  coef = i_coef == 0 ? nothing : [fields[i_coef] == "" ? 1.0 : parse_number(fields[i_coef], file) for fields in lines]
  return OptimizeGRASConstraints1(constraint=[fields[i_name] for fields in lines], dims=dim_arrays(lines, i_dims), coef=coef)
end

"""constraints2.csv: constraint,value."""
function read_constraints2(file::String)::OptimizeGRASConstraints2
  lines, header = read_table(file)
  i_name = column(header, "constraint", file)
  i_value = column(header, "value", file)
  check_columns(header, file, nothing, i_name, i_value)
  return OptimizeGRASConstraints2(
    constraint=[fields[i_name] for fields in lines],
    value=[parse_number(fields[i_value], file) for fields in lines],
  )
end

"""output.csv: dim1,dim2,...,value. Numbers are written so that they read back exactly."""
function write_output(file::String, output::OptimizeGRASOutput)
  sep = string(separator[])
  n_dims = length(output.dims)
  open(file, "w") do io
    println(io, join([["dim$d" for d in 1:n_dims]; "value"], sep))
    for k in eachindex(output.value)
      println(io, join([[output.dims[d][k] for d in 1:n_dims]; format_number(output.value[k])], sep))
    end
  end
  return nothing
end

"""Read a separated file into (lines, header): the header is the first non-empty line, fields are trimmed."""
function read_table(file::String)
  header = nothing
  lines = Vector{Vector{String}}()
  for (i, line) in enumerate(readlines(file))
    if i == 1 && startswith(line, "\ufeff")
      line = line[nextind(line, 1):end]   # skip a BOM
    end
    isempty(strip(line)) && continue
    fields = [String(strip(field)) for field in split(line, separator[])]
    if header === nothing
      header = fields
      continue
    end
    length(fields) != length(header) &&
      error("$file: expected $(length(header)) fields (as in the header), got $(length(fields)) in the line '$line'")
    push!(lines, fields)
  end
  header === nothing && error("$file: the file is empty (a header line is expected)")
  return lines, header
end

"""Positions of the columns dim1, dim2, ... in the header (starting at dim1, without gaps)."""
function dim_columns(header::Vector{String}, file::String)
  columns = Int[]
  while true
    i = find_column(header, "dim$(length(columns) + 1)")
    i == 0 && break
    push!(columns, i)
  end
  isempty(columns) && error("$file: expected the columns dim1, dim2, ... (at least dim1)")
  return columns
end

"""The columns dim1, dim2, ... as vectors, one element per line."""
dim_arrays(lines::Vector{Vector{String}}, i_dims::Vector{Int}) = [[fields[i] for fields in lines] for i in i_dims]

"""Error if the header has an unknown column (not in i_dims or others; 0 = not there), or a column twice."""
function check_columns(header::Vector{String}, file::String, i_dims::Union{Nothing,Vector{Int}}, others::Int...)
  for i in eachindex(header)
    ((i_dims !== nothing && i in i_dims) || i in others) && continue
    find_column(header, header[i]) != i && error("$file: the column '$(header[i])' appears more than once")
    error("$file: unknown column '$(header[i])' (dimension columns must be dim1, dim2, ... without gaps)")
  end
  return nothing
end

function parse_dim(s::String, file::String)
  ls = lowercase(s)
  if length(ls) > 3 && startswith(ls, "dim") && all(isdigit, ls[4:end])
    d = tryparse(Int, ls[4:end])
    (d !== nothing && d >= 1) && return d
  end
  error("$file: expected dim1, dim2, ... in the dim column, got '$s'")
end

"""Position of the column in the header (case-insensitive), or 0 if it is not there."""
function find_column(header::Vector{String}, name::String)
  i = findfirst(h -> lowercase(h) == lowercase(name), header)
  return i === nothing ? 0 : i
end

function column(header::Vector{String}, name::String, file::String)
  i = find_column(header, name)
  i == 0 && error("$file: expected a '$name' column in the header")
  return i
end

function parse_number(s::String, file::String)
  d = tryparse(Float64, s)
  d === nothing && error("$file: could not read '$s' as a number")
  return d
end

"""Round-trip text for a number (as "G17" in C#). Adding 0 turns a negative zero into 0."""
format_number(d::Float64) = @sprintf("%.17g", d + 0.0)

end # module
