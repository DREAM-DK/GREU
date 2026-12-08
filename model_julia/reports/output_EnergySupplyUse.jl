# Write one 2019 table of physical supply, the product total, and physical use.
# Keep iB, iC19, iD, and iE37_39. Sum the other industries.
# Read data/energy_balance/energy_balance.csv, so the EnergyBalance module need not be loaded.
include(joinpath(@__DIR__, "..", "DataUtils.jl"))
include(joinpath(@__DIR__, "..", "modules", "InputOutputSettings.jl"))

using DREAMMakieTheme: report_section, report_table, write_html_report

import .DataUtils: read_cells
import .InputOutputSettings: cell_tolerance, industry_label

const energy_balance_file = joinpath(@__DIR__, "..", "data", "energy_balance", "energy_balance.csv")
const qESupply_e_d = read_cells(energy_balance_file, "qESupply_e_d")
const qEUse_e_d = read_cells(energy_balance_file, "qEUse_e_d")
const account = sort!(unique(d for (_, d, _) in [keys(qESupply_e_d)...; keys(qEUse_e_d)...]))
const energy_product = sort!(unique(e for (e, _, _) in [keys(qESupply_e_d)...; keys(qEUse_e_d)...]))

# ============================================================================
# Table
# ============================================================================
"""Write `model_julia/output/output_EnergySupplyUse.html` from the energy balance data."""
function write_output_EnergySupplyUse()
  # Names follow the PEFA product list in EnergyBalanceSettings.jl.
  product_name = Dict(
    :N01 => "Fossil natural energy inputs",
    :N02 => "Nuclear natural energy inputs",
    :N03 => "Hydro",
    :N04 => "Wind",
    :N05 => "Solar",
    :N06 => "Biomass natural energy inputs",
    :N07 => "Other renewable natural energy inputs",
    :P08 => "Hard coal",
    :P09 => "Brown coal and peat",
    :P10 => "Derived gases",
    :P11 => "Secondary coal products",
    :P12 => "Crude oil",
    :P13 => "Natural gas",
    :P14 => "Motor spirit",
    :P15 => "Kerosenes",
    :P16 => "Naphtha",
    :P17 => "Transport diesel",
    :P18 => "Heating and other gas oil",
    :P19 => "Residual fuel oil",
    :P20 => "Refinery gas, ethane and LPG",
    :P21 => "Other petroleum products",
    :P22 => "Nuclear fuel",
    :P23 => "Wood and solid biomass",
    :P24 => "Liquid biofuels",
    :P25 => "Biogas",
    :P26 => "Electricity",
    :P27 => "Heat",
    :R28 => "Renewable waste",
    :R29 => "Non-renewable waste",
    :R30 => "Energy losses",
    :R31 => "Energy in non-energy products",
  )
  own_industry = [:iB, :iC19, :iD, :iE37_39]
  boundary = [:environment, :households, :inventories, :rest_of_world]
  product_label(p) = haskey(product_name, p) ? "$(p) · $(product_name[p])" : error("Product $p needs a name.")
  read_cell(cells, key) = get(cells, key, nothing)
  shown(value) = value !== nothing && abs(value) > cell_tolerance
  function side_sum(cells, product, members)
    values = [cells[(product, d)] for d in members if shown(cells[(product, d)])]
    return isempty(values) ? nothing : sum(values)
  end

  year = 2019
  supply_cells = Dict((e, d) => read_cell(qESupply_e_d, (e, d, year)) for e in energy_product, d in account)
  use_cells = Dict((e, d) => read_cell(qEUse_e_d, (e, d, year)) for e in energy_product, d in account)
  active(d) = any(e -> shown(supply_cells[(e, d)]) || shown(use_cells[(e, d)]), energy_product)
  products = [e for e in energy_product if any(d -> shown(supply_cells[(e, d)]) || shown(use_cells[(e, d)]), account)]
  @assert !isempty(products) "2019 needs physical energy supply or use."
  own = [d for d in own_industry if active(d)]
  other_industries = [d for d in account if haskey(industry_label, d) && d ∉ own_industry && active(d)]
  boundaries = [d for d in boundary if active(d)]
  groups = [
    ("environment", [:environment])
    [(string(d), [d]) for d in own]
    ("Other industries", other_industries)
    [(string(d), [d]) for d in boundaries if d != :environment]
  ]
  groups = [(label, members) for (label, members) in groups if !isempty(members) && any(active, members)]
  @assert !isempty(groups) "2019 needs an energy account."
  categories = [header(label) for (label, _) in groups]
  n_group = length(groups)
  # Account names on the first header row. Supply and Use sit on the row below them.
  column_labels = [
    [categories; "Total"; categories],
    [fill("", n_group); ""; fill("", n_group)],
  ]
  # PrettyTables comes in with the report theme. It is not a direct project dependency.
  MergeCells = Base.loaded_modules[only(k for k in keys(Base.loaded_modules) if k.name == "PrettyTables")].MergeCells
  merges = MergeCells[]
  if n_group > 1
    push!(merges, MergeCells(2, 1, n_group, "Supply"), MergeCells(2, n_group + 2, n_group, "Use"))
  else
    column_labels[2][1] = "Supply"
    column_labels[2][end] = "Use"
  end
  flows = Matrix{Union{Nothing,Float64}}(undef, length(products), length(column_labels[1]))
  for (i, e) in enumerate(products)
    for (j, (_, members)) in enumerate(groups)
      flows[i, j] = side_sum(supply_cells, e, members)
      flows[i, n_group + 1 + j] = side_sum(use_cells, e, members)
    end
    supply_total = side_sum(supply_cells, e, account)
    flows[i, n_group + 1] = supply_total === nothing ? side_sum(use_cells, e, account) : supply_total
  end
  scale = maximum(abs, (value for value in flows if value !== nothing))
  table = report_table(flows;
    column_labels, merge_column_label_cells=merges, line_breaks=true,
    row_labels=product_label.(products),
    stubhead_label="Product",
    format=format_output,
    shade=(data, i, j) -> data[i, j] === nothing ? nothing : abs(data[i, j]),
    shade_scale=scale)
  legend = report_table(reshape([industry_label[d] for d in own], :, 1);
    column_labels=["Name"], row_labels=string.(own), stubhead_label="Code")
  return write_html_report(joinpath(@__DIR__, "..", "output", "output_EnergySupplyUse.html"), [
    report_section("Supply and use", ["Column codes" => legend, "Physical energy by product" => table]; wide=true,
      description="Petajoules in $year, rounded to the nearest petajoule. Supply by account, then the product total, then use by the same accounts. iB, iC19, iD, and iE37_39 each have a column. The other industries are summed. A dash means no flow."),
  ]; title="Physical energy supply and use", subtitle="Year $year.")
end

# Break a multi-word header so the column can stay narrow.
function header(label)
  text = replace(label, "_" => " ")
  space = findlast(' ', text)
  return isnothing(space) ? text : text[1:space-1] * "\n" * text[space+1:end]
end

format_output(::Nothing) = "—"
function format_output(value::Real)
  rounded = round(Int, value)
  sign = rounded < 0 ? "-" : ""
  digits = string(abs(rounded))
  return sign * reverse(join(Iterators.partition(reverse(digits), 3), "."))
end

write_output_EnergySupplyUse()
