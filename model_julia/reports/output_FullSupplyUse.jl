# Write one supply and use table for every product in qY_p_i and qPurchaserUse_p_u_o.
# Supply is domestic output by industry plus imports. Use sums purchaser use and margin services.
# The two sides have the same sum. Read the calibration-year cells. Do not solve or change them.

include(joinpath(@__DIR__, "..", "DataUtils.jl"))
include(joinpath(@__DIR__, "..", "modules", "InputOutputSettings.jl"))
isdefined(@__MODULE__, :Settings) || include(joinpath(@__DIR__, "..", "Settings.jl"))

using DREAMMakieTheme: report_section, report_table, write_html_report
using Printf: @sprintf

import .DataUtils: read_cells
import .InputOutputSettings:
  cell_tolerance,
  final_uses,
  group_label,
  industry_label,
  input_output_data_dir,
  origin,
  product,
  product_members,
  source_industry
import .Settings: calibration_year

# ============================================================================
# Cells
# ============================================================================
const supply_file = joinpath(input_output_data_dir, "input_output_supply.csv")
const purchaser_use_file = joinpath(input_output_data_dir, "input_output_purchaser_use.csv")
const margin_file = joinpath(input_output_data_dir, "input_output_margins.csv")
const qY_p_i = read_cells(supply_file, "qY_p_i")
const qPurchaserUse_p_u_o = read_cells(purchaser_use_file, "qPurchaserUse_p_u_o")
const qMarginService_s_u_o = read_cells(margin_file, "qMarginService_s_u_o")

const final_use_name = Dict(
  :C => "Household consumption",
  :G => "Government consumption",
  :X => "Exports",
  :K => "Fixed investment",
  :INV => "Change in inventories",
  :import => "Imports",
)

# qSupply_p_o[p,o] sums purchaser use and margin services over users.
# Its domestic part equals qY_p_i summed over industries.

# ============================================================================
# Table
# ============================================================================
product_label(p) = haskey(product_members, p) ?
  group_label(replace(string(p), "_" => "-"), product_members[p]) :
  string(p)

column_name(code) = get(industry_label, code, get(final_use_name, code, string(code)))
column_header(code) = code == :import ? "Import" : string(code)

format_output(::Nothing) = "—"
format_output(value::Real) = @sprintf("%.1f", value)

shown(value) = value !== nothing && abs(value) > cell_tolerance

"""Keep the settings order, then any code the settings do not list."""
function ordered(codes, preferred)
  known = [code for code in preferred if code in codes]
  rest = sort([code for code in codes if code ∉ preferred])
  return [known; rest]
end

"""Sum one product and origin over the user index. A missing cell is zero."""
function origin_total(cells, product, source, year)
  return sum(
    value for ((p, _, o, cell_year), value) in cells
    if p == product && o == source && cell_year == year;
    init = 0.0,
  )
end

"""Supply by product and origin: purchaser use plus margin services."""
qSupply(product, source, year) =
  origin_total(qPurchaserUse_p_u_o, product, source, year) +
  origin_total(qMarginService_s_u_o, product, source, year)

"""Use by product and user, summed over origin."""
function use_at(product, user, year)
  return sum(
    get(qPurchaserUse_p_u_o, (product, user, source, year), 0.0) +
    get(qMarginService_s_u_o, (product, user, source, year), 0.0)
    for source in origin
  )
end

"""Write `model_julia/output/output_FullSupplyUse.html` for the calibration year."""
function write_output_FullSupplyUse()
  year = calibration_year
  output_products = Set(p for ((p, _, cell_year), value) in qY_p_i if cell_year == year && shown(value))
  used_products = Set(p for ((p, _, _, cell_year), value) in qPurchaserUse_p_u_o if cell_year == year && shown(value))
  union!(used_products, (s for ((s, _, _, cell_year), value) in qMarginService_s_u_o if cell_year == year && shown(value)))
  products = ordered(output_products ∪ used_products, product)
  @assert !isempty(products) "$year needs a product in supply or use."
  for p in products
    output = sum(value for ((product, _, cell_year), value) in qY_p_i if product == p && cell_year == year; init = 0.0)
    @assert abs(output - qSupply(p, :domestic, year)) <= 1e-6 "$p domestic supply must equal output summed over industries"
  end
  industries = ordered(
    Set(i for ((_, i, cell_year), value) in qY_p_i if cell_year == year && shown(value)),
    source_industry,
  )
  users = ordered(
    Set(u for ((_, u, _, cell_year), value) in qPurchaserUse_p_u_o if cell_year == year && shown(value)) ∪
    Set(u for ((_, u, _, cell_year), value) in qMarginService_s_u_o if cell_year == year && shown(value)),
    [source_industry; final_uses],
  )
  supply_columns = [industries; :import]
  @assert !isempty(industries) && !isempty(users) "$year needs supply and use."
  n_supply = length(supply_columns)
  n_use = length(users)
  column_labels = [
    [column_header.(supply_columns); "Total"; column_header.(users)],
    [fill("", n_supply); ""; fill("", n_use)],
  ]
  MergeCells = Base.loaded_modules[only(k for k in keys(Base.loaded_modules) if k.name == "PrettyTables")].MergeCells
  merges = MergeCells[]
  if n_supply > 1
    push!(merges, MergeCells(2, 1, n_supply, "Supply"))
  else
    column_labels[2][1] = "Supply"
  end
  if n_use > 1
    push!(merges, MergeCells(2, n_supply + 2, n_use, "Use"))
  else
    column_labels[2][end] = "Use"
  end
  flows = Matrix{Union{Nothing,Float64}}(undef, length(products), n_supply + 1 + n_use)
  for (i, p) in enumerate(products)
    for (j, industry) in enumerate(industries)
      output = get(qY_p_i, (p, industry, year), nothing)
      flows[i, j] = shown(output) ? output : nothing
    end
    imports = qSupply(p, :import, year)
    flows[i, n_supply] = shown(imports) ? imports : nothing
    for (j, user) in enumerate(users)
      use = use_at(p, user, year)
      flows[i, n_supply + 1 + j] = shown(use) ? use : nothing
    end
    total = qSupply(p, :domestic, year) + imports
    flows[i, n_supply + 1] = shown(total) ? total : nothing
    @assert abs(total - sum(use_at(p, user, year) for user in users)) <= 1e-6 "$p supply and use must match"
  end
  scale = maximum(abs, (value for value in flows if value !== nothing))
  table = report_table(flows;
    column_labels, merge_column_label_cells=merges, line_breaks=true,
    row_labels=product_label.(products),
    stubhead_label="Product",
    format=format_output,
    shade=(data, i, j) -> data[i, j] === nothing ? nothing : abs(data[i, j]),
    shade_scale=scale)
  legend_codes = ordered(Set([industries; :import; users]), [source_industry; :import; final_uses])
  legend = report_table(reshape([column_name(code) for code in legend_codes], :, 1);
    column_labels=["Name"], row_labels=column_header.(legend_codes), stubhead_label="Code")
  return write_html_report(joinpath(@__DIR__, "..", "output", "output_FullSupplyUse.html"), [
    report_section("Supply and use", ["Column codes" => legend, "Supply and use by product" => table]; wide=true,
      description="Million euro in $year. Supply is domestic output by industry plus the import part of qSupply_p_o. That import part, and the domestic part, sum purchaser use and margin services. Use by column does the same and sums domestic and import. The two sides have the same sum. A dash means no flow."),
  ]; title="Supply and use", subtitle="Calibration year $year.")
end

write_output_FullSupplyUse()
