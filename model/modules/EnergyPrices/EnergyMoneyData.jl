# Split the money for B05, B06, C19 and D into energy products for each buyer,
# seller and origin, from the first data year to the calibration year. The start
# is the energy key's basic price per GJ times PJ from the energy account. GRAS
# then meets each buyer's and seller's money and makes sales equal purchases for
# each energy product and origin. Basic prices only; margins and taxes come later.

include(joinpath(@__DIR__, "..", "..", "Settings.jl"))
include(joinpath(@__DIR__, "..", "..", "DataUtils.jl"))
include(joinpath(@__DIR__, "..", "Balancing.jl"))

module EnergyMoneyData

using CSV
using DataFrames
import ..Settings: first_data_year, calibration_year
import ..DataUtils: read_cells
import ..Balancing

const data_dir = joinpath(@__DIR__, "..", "..", "data")
const energy_prices_data_dir = joinpath(data_dir, "energy_prices")
const origins = [:domestic, :import]
const money_tolerance = 0.005  # mio EUR; the sources round to 0.01
const tolerance = 1e-9
const gras_options = Balancing.OptimizeGRASOptions(tol = 1e-6)

# Final uses that the energy account books under another name. Capital formation and government use no energy.
const use_account = Dict(:C => :households, :X => :rest_of_world, :INV => :inventories)
const buyer_type = Dict(:households => :households, :rest_of_world => :exports, :inventories => :inventories)

# The industry that makes each money product.
const own_industry = Dict(:B05 => :iB, :B06 => :iB, :C19 => :iC19, :D => :iD)

# ============================================================================
# Read data
# ============================================================================
function read_inputs()
  key = CSV.read(joinpath(energy_prices_data_dir, "energy_key.csv"), DataFrame)
  io = joinpath(data_dir, "input_output")
  energy_balance = joinpath(data_dir, "energy_balance", "energy_balance.csv")
  return (;
    products = Symbol.(unique(key.product)),
    energy = Dict(Symbol(p) => Symbol.(unique(key.energy[key.product .== p])) for p in unique(key.product)),
    price = Dict((Symbol(r.product), Symbol(r.energy), Symbol(r.type)) => r.basic for r in eachrow(key)),
    supply = read_cells(joinpath(io, "input_output_supply.csv"), "qY_p_i"),
    use = read_cells(joinpath(io, "input_output_purchaser_use.csv"), "qPurchaserUse_p_u_o"),
    use_total = read_cells(joinpath(io, "input_output_purchaser_use.csv"), "qPurchaserUse_p_u"),
    use_b = read_cells(joinpath(energy_prices_data_dir, "energy_prices.csv"), "qPurchaserUseB_p_u_o"),
    pj_use = read_cells(energy_balance, "qEUse_e_d"),
    pj_supply = read_cells(energy_balance, "qESupply_e_d"),
  )
end

# ============================================================================
# Energy (PJ)
# ============================================================================
"""PJ of energy product e that an account sells (side :supply) or buys (side :use) within money product p."""
function pj(data, p, e, side, account, t)
  e == :P13 && return gas_pj(data, p, side, account, t)
  return get(side == :supply ? data.pj_supply : data.pj_use, (e, account, t), 0.0)
end

"""Gas follows its seller: extraction and imports sell bulk gas (B06), the others grid gas (D). iD buys as B06
the gas it sells on, and extraction's own use of its gas carries no money."""
function gas_pj(data, p, side, account, t)
  if side == :supply
    bulk = account in (:iB, :rest_of_world)
    return bulk == (p == :B06) ? get(data.pj_supply, (:P13, account, t), 0.0) : 0.0
  end
  account == :iB && return 0.0
  used = get(data.pj_use, (:P13, account, t), 0.0)
  account == :iD || return p == :D ? used : 0.0
  resold = min(used, get(data.pj_supply, (:P13, :iD, t), 0.0))
  return p == :B06 ? resold : used - resold
end

"""Imports' share of energy product e's total supply within money product p."""
function import_share(data, p, e, t)
  total = sum(pj(data, p, e, :supply, a, t) for (f, a, y) in keys(data.pj_supply) if f == e && y == t; init = 0.0)
  return iszero(total) ? 0.0 : pj(data, p, e, :supply, :rest_of_world, t) / total
end

account(side, who) = side == :supply ? (who == :import ? :rest_of_world : who) : get(use_account, who, who)

# ============================================================================
# Money (mio EUR)
# ============================================================================
"""Each buyer's and seller's money by origin; sellers are negative. B05 and B06 come from Eurostat's split of B,
with iB as their domestic seller; the other products from the supply and use tables."""
function money_columns(data, p, t)
  b = p in (:B05, :B06)
  use = [(origin = o, side = :use, who = u, money = v) for ((q, u, o, y), v) in (b ? data.use_b : data.use) if q == p && y == t]
  imports = [(origin = :import, side = :supply, who = :import, money = -c.money) for c in use if c.origin == :import]
  domestic = b ? [(origin = :domestic, side = :supply, who = :iB, money = -c.money) for c in use if c.origin == :domestic] :
    [(origin = :domestic, side = :supply, who = i, money = -v) for ((q, i, y), v) in data.supply if q == p && y == t]
  cols = combine(groupby(DataFrame([use; imports; domestic]), [:origin, :side, :who]), :money => sum => :money)
  return cols[abs.(cols.money) .> money_tolerance, :]
end

"""Households' purchases abroad are imports with households' product mix (InputOutputData.jl). Eurostat's split
of B comes before that addition, so B gives the share, which is the same for every product in a year."""
households_abroad(data, t) = 1 - sum(v for ((p, u, o, y), v) in data.use_b if u == :C && y == t) / data.use_total[(:B, :C, t)]

"""Take households' purchases abroad out of their imported money and out of imports."""
function take_out_abroad!(cols, rest, share)
  c = findfirst((cols.origin .== :import) .& (cols.side .== :use) .& (cols.who .== :C))
  m = findfirst((cols.origin .== :import) .& (cols.who .== :import))
  v = share * sum(cols.money[(cols.side .== :use) .& (cols.who .== :C)])
  cols.money[c] -= v
  cols.money[m] += v
  push!(rest, (origin = :import, side = :use, who = :C, reason = "households abroad", value = v),
    (origin = :import, side = :supply, who = :import, reason = "households abroad", value = -v))
end

# ============================================================================
# Inventories
# ============================================================================
converged(info) = info.status == Balancing.EGrasStatus.Ok && info.iterations > 0

"""Inventory cells by origin and energy product, set before balancing and held. First the total: key price x PJ
scaled once to the inventories' money, then each product split by origin so that each origin meets its money
(GRAS, starting from the import share). If the total's sign disagrees with PJ or the split has no solution, each
origin on its own where its sign agrees with PJ; otherwise its money is not energy."""
function hold_inventories!(cols, rest, data, p, t, share)
  inv = (cols.side .== :use) .& (cols.who .== :INV)
  money = Dict(o => sum(cols.money[inv .& (cols.origin .== o)]; init = 0.0) for o in origins)
  deleteat!(cols, inv)
  energy = data.energy[p]
  s = Dict(e => data.price[(p, e, :inventories)] * pj(data, p, e, :use, :inventories, t) for e in energy)
  held = Dict(o => Dict(e => 0.0 for e in energy) for o in origins)
  total, total_money = sum(values(s)), sum(values(money))
  if total * total_money > 0
    split = split_by_origin(Dict(e => v * total_money / total for (e, v) in s if v != 0), money, share)
    split === nothing || return Dict(o => merge(held[o], split[o]) for o in origins)
  end
  for o in origins
    s_o = Dict(e => s[e] * share[o][e] for e in energy)
    if sum(values(s_o)) * money[o] > 0
      held[o] = Dict(e => v * money[o] / sum(values(s_o)) for (e, v) in s_o)
    elseif money[o] != 0
      push!(rest, (origin = o, side = :use, who = :INV, reason = "inventories: PJ and money disagree in sign", value = money[o]))
    end
  end
  return held
end

"""Split each energy product's inventory into origins that meet the inventories' money of each origin, or nothing."""
function split_by_origin(by_product, money, share)
  cells = [(o, e, v * share[o][e]) for o in origins for (e, v) in by_product if v * share[o][e] != 0]
  input1 = Balancing.OptimizeGRASInput1(dims = [string.(first.(cells)), string.(getindex.(cells, 2))], value = last.(cells))
  input2 = Balancing.OptimizeGRASInput2(dim = [fill(1, length(origins)); fill(2, length(by_product))],
    element = [string.(origins); string.(keys(by_product))], value = [[money[o] for o in origins]; collect(values(by_product))])
  out = Balancing.gras(input1, input2, nothing, nothing, gras_options)
  converged(out.info) || return nothing
  return Dict(o => Dict(e => v for ((c, e, _), v) in zip(cells, out.value) if c == o) for o in origins)
end

"""The held inventory cells in the form of the balanced cells. Their PJ is the inventories' PJ times the origin's share."""
function inventory_cells(data, p, t, held, share)
  rows = [(product = p, year = t, origin = o, energy = e, side = :use, who = :INV, value = held[o][e],
           pj = pj(data, p, e, :use, :inventories, t) * share[o][e]) for o in origins for e in data.energy[p] if abs(held[o][e]) > tolerance]
  return DataFrame(rows)
end

# ============================================================================
# One table: a money product, a year and an origin
# ============================================================================
"""Start cell (value, PJ): the key's price for the buyer or seller type times PJ. A buyer's PJ is its share of the origin."""
function start_cell(data, p, t, o, side, who, e, share)
  a = account(side, who)
  if side == :supply
    q = pj(data, p, e, :supply, a, t)
    return (-data.price[(p, e, a == :rest_of_world ? :imports : :domestic)] * q, q)
  end
  q = pj(data, p, e, :use, a, t) * share[o][e]
  return (data.price[(p, e, get(buyer_type, a, :industries))] * q, q)
end

"""An energy industry that buys its own product pays the key's prices at the level other industries pay in the same
table. What it pays beyond that is trade within the industry. It leaves the buyer and the seller: the industry
itself, or imports."""
function take_out_own_trade!(cols, rest, cells, p, o)
  own = own_industry[p]
  buyer = findfirst((cols.side .== :use) .& (cols.who .== own))
  buyer === nothing && return
  start(who) = sum(x.start[1] for x in cells if x.side == :use && x.who == who; init = 0.0)
  others = [c for c in eachrow(cols) if c.side == :use && c.who != own && get(buyer_type, account(:use, c.who), :industries) == :industries]
  @assert !isempty(others) "$p $o: $own buys its own product and no other industry does"
  level = sum(c.money for c in others) / sum(start(c.who) for c in others)
  excess = cols.money[buyer] - level * start(own)
  excess > tolerance || return
  seller = findfirst((cols.side .== :supply) .& (cols.who .== (o == :import ? :import : own)))
  @assert seller !== nothing && cols.money[seller] + excess < 0 "$p $o: no seller to take $own's trade of $excess"
  cols.money[buyer] -= excess
  cols.money[seller] += excess
  push!(rest, (origin = o, side = :use, who = own, reason = "trade within the industry", value = excess),
    (origin = o, side = :supply, who = cols.who[seller], reason = "trade within the industry", value = -excess))
end

"""Spread what is left between sellers and buyers over the larger side, in proportion to money."""
function close_gap!(cols, rest, o, held)
  gap = sum(cols.money) + sum(values(held))
  abs(gap) > tolerance || return
  larger = cols.side .== (gap > 0 ? :use : :supply)
  @assert any(larger) "a gap of $gap and no column to take it"
  taken = gap .* cols.money[larger] ./ sum(cols.money[larger])
  cols.money[larger] .-= taken
  append!(rest, [(origin = o, side = c.side, who = c.who, reason = "gap between sellers and buyers", value = v)
                 for (c, v) in zip(eachrow(cols[larger, :]), taken) if abs(v) > gras_options.tol])
end

"""Balance one table with GRAS. Return its cells: money (positive for buyers and sellers) and PJ."""
function balance_table(data, p, t, o, cols, held, share, rest)
  energy = data.energy[p]
  column(c) = (c.side, c.who)  # iD, for one, both buys and sells
  cells = [(e = e, side = c.side, who = c.who, start = start_cell(data, p, t, o, c.side, c.who, e, share)) for c in eachrow(cols) for e in energy]
  no_pj = Set(column(c) for c in eachrow(cols) if all(abs(x.start[1]) < 1e-12 for x in cells if column(x) == column(c)))
  append!(rest, [(origin = o, side = c.side, who = c.who, reason = "money but no PJ", value = c.money) for c in eachrow(cols) if column(c) in no_pj])
  cols = cols[[!(column(c) in no_pj) for c in eachrow(cols)], :]
  take_out_own_trade!(cols, rest, cells, p, o)
  close_gap!(cols, rest, o, held)
  cols = cols[abs.(cols.money) .> tolerance, :]
  kept = Set(column.(eachrow(cols)))
  cells = [x for x in cells if x.start[1] != 0 && column(x) in kept]
  rows = [e for e in energy if any(x.e == e for x in cells) || abs(held[e]) > tolerance]
  isempty(cells) && isempty(rows) && return DataFrame()
  name(side, who) = string(side, "_", who)
  input1 = Balancing.OptimizeGRASInput1(dims = [string.(getfield.(cells, :e)), name.(getfield.(cells, :side), getfield.(cells, :who))],
    value = [x.start[1] for x in cells])
  input2 = Balancing.OptimizeGRASInput2(dim = [fill(1, length(rows)); fill(2, nrow(cols))],
    element = [string.(rows); name.(cols.side, cols.who)], value = [[-held[e] for e in rows]; cols.money])
  out = Balancing.gras(input1, input2, nothing, nothing, gras_options)
  @assert converged(out.info) "GRAS failed for $p $t $o: $(out.info.status), $(out.info.worst_name)"
  return DataFrame(product = p, year = t, origin = o, energy = getfield.(cells, :e), side = getfield.(cells, :side),
    who = getfield.(cells, :who), value = [x.side == :supply ? -v : v for (x, v) in zip(cells, out.value)],
    pj = [x.start[2] for x in cells])
end

# ============================================================================
# All tables
# ============================================================================
function split_money(data, p, t)
  cols = money_columns(data, p, t)
  rest = NamedTuple[]
  p == :D && any((cols.origin .== :import) .& (cols.who .== :C)) && take_out_abroad!(cols, rest, households_abroad(data, t))
  share = Dict(:import => Dict(e => import_share(data, p, e, t) for e in data.energy[p]))
  share[:domestic] = Dict(e => 1 - v for (e, v) in share[:import])
  held = hold_inventories!(cols, rest, data, p, t, share)
  cells = vcat([balance_table(data, p, t, o, cols[cols.origin .== o, :], held[o], share, rest) for o in origins]...,
    inventory_cells(data, p, t, held, share))
  return cells, DataFrame([(product = p, year = t, r...) for r in rest])
end

function refresh_energy_money_data!(dir = energy_prices_data_dir)
  data = read_inputs()
  splits = [split_money(data, p, t) for t in first_data_year:calibration_year for p in data.products]
  money = vcat(first.(splits)...)
  prices = combine(groupby(money, [:product, :year, :energy, :side, :who]), :value => sum => :value, :pj => sum => :pj)
  prices.eur_per_gj = prices.value ./ prices.pj
  CSV.write(joinpath(dir, "energy_money.csv"), money)
  CSV.write(joinpath(dir, "energy_money_rest.csv"), vcat(last.(splits)...))
  CSV.write(joinpath(dir, "energy_basic_prices.csv"), prices)
  return nothing
end

end # module

if abspath(PROGRAM_FILE) == abspath(@__FILE__)
  EnergyMoneyData.refresh_energy_money_data!()
end
