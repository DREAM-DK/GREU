# Compare domestic supply and use of B, C19 and D in the input-output data with energy_money.csv and energy_money_rest.csv.
# Supply starts from qY_p_i, use from domestic qPurchaserUse_p_u_o. One table per product and side: the input-output
# row, one row per energy product, one for the rest, and the residual (BX, C19X, DX). Columns are sellers or buyers.
# Imports get one table per product: supply from the single seller import, then use split on buyers.
# Value in mio EUR in the calibration year, not PJ. Read the cells only. Do not solve or change them.

include(joinpath(@__DIR__, "..", "DataUtils.jl"))
include(joinpath(@__DIR__, "..", "modules", "InputOutputSettings.jl"))
isdefined(@__MODULE__, :Settings) || include(joinpath(@__DIR__, "..", "Settings.jl"))

using CSV
using DataFrames
using DREAMMakieTheme: report_section, report_table, write_html_report
using Printf: @sprintf

import .DataUtils: read_cells
import .InputOutputSettings: cell_tolerance, final_uses, industry_label, input_output_data_dir, source_industry
import .Settings: calibration_year

# ============================================================================
# Cells
# ============================================================================
const energy_prices_data_dir = joinpath(@__DIR__, "..", "data", "energy_prices")
const qY_p_i = read_cells(joinpath(input_output_data_dir, "input_output_supply.csv"), "qY_p_i")
const qPurchaserUse_p_u_o = read_cells(joinpath(input_output_data_dir, "input_output_purchaser_use.csv"), "qPurchaserUse_p_u_o")
const energy_key = CSV.read(joinpath(energy_prices_data_dir, "energy_key.csv"), DataFrame)
const energy_money = CSV.read(joinpath(energy_prices_data_dir, "energy_money.csv"), DataFrame)
const energy_money_rest = CSV.read(joinpath(energy_prices_data_dir, "energy_money_rest.csv"), DataFrame)

# energy_money_rest.csv books sellers as negative; energy_money.csv books both sides as positive.
const rest_sign = Dict("supply" => -1, "use" => 1)

const final_use_name = Dict(
  :C => "Household consumption",
  :G => "Government consumption",
  :X => "Exports",
  :K => "Fixed investment",
  :INV => "Change in inventories",
)

"""Energy products in a money product, in the energy key's order."""
energy_products(p) = Symbol.(unique(energy_key.energy[energy_key.product .== string(p)]))

"""The input-output row of `product`, keyed by seller or buyer."""
io_cells(::Val{:supply}, product, year) = Dict(i => v for ((p, i, t), v) in qY_p_i if p == product && t == year)
io_cells(::Val{:use}, product, year) =
  Dict(u => v for ((p, u, o, t), v) in qPurchaserUse_p_u_o if p == product && o == :domestic && t == year)

io_label(::Val{:supply}, product) = "qY_p_i · $product"
io_label(::Val{:use}, product) = "qPurchaserUse_p_u_o · $product · domestic"

"""Cells of one origin and side in energy_money.csv for one year, keyed by product, energy product and seller or buyer."""
function money_cells(year, origin, side)
  df = energy_money[(energy_money.year .== year) .& (energy_money.origin .== origin) .& (energy_money.side .== side), :]
  cells = Dict((Symbol(r.product), Symbol(r.energy), Symbol(r.who)) => r.value for r in eachrow(df))
  @assert length(cells) == nrow(df) "energy_money.csv has more than one $origin $side cell per product, energy product and account in $year"
  return cells
end

"""Cells of one origin and side in energy_money_rest.csv for one year and the given products, summed by seller or
buyer over products and reasons, with the sign of energy_money.csv."""
function rest_cells(year, origin, side, parts)
  df = energy_money_rest[(energy_money_rest.year .== year) .& (energy_money_rest.origin .== origin) .&
    (energy_money_rest.side .== side) .& in.(Symbol.(energy_money_rest.product), Ref(parts)), :]
  sums = combine(groupby(df, :who), :value => sum => :value)
  return Dict(Symbol(r.who) => rest_sign[side] * r.value for r in eachrow(sums))
end

# ============================================================================
# Table
# ============================================================================
format_output(::Nothing) = "—"
format_output(value::Real) = @sprintf("%.1f", value)

shown(value) = value !== nothing && abs(value) > cell_tolerance
display_value(value) = shown(value) ? value : nothing

"""Keep the settings order, then any code the settings do not list."""
function ordered(codes, preferred)
  known = [code for code in preferred if code in codes]
  rest = sort([code for code in codes if code ∉ preferred])
  return [known; rest]
end

"""The input-output row of `product` on `side`, the domestic cells of each energy product in `parts`, the rest,
and the residual `<product>X`: the input-output row less all the other rows."""
function flow_table(side, product, parts, year)
  io = io_cells(Val(Symbol(side)), product, year)
  money = money_cells(year, "domestic", side)
  rest = rest_cells(year, "domestic", side, parts)
  energy = [(p, e) for p in parts for e in energy_products(p)]
  accounts = ordered(
    Set(a for (a, v) in io if shown(v)) ∪
    Set(a for ((p, _, a), v) in money if p in parts && shown(v)) ∪
    Set(a for (a, v) in rest if shown(v)),
    [source_industry; final_uses],
  )
  @assert !isempty(accounts) "$year needs domestic $side of $product."
  top = [get(io, a, 0.0) for a in accounts]
  parts_rows = [[[get(money, (p, e, a), 0.0) for a in accounts] for (p, e) in energy];
                [[get(rest, a, 0.0) for a in accounts]]]
  rows = [[row; sum(row)] for row in [[top]; parts_rows; [top .- sum(parts_rows)]]]
  flows = [display_value(rows[r][j]) for r in eachindex(rows), j in eachindex(first(rows))]
  scale = maximum(abs, (v for v in flows[:, 1:end-1] if v !== nothing); init=0.0)
  table = report_table(flows;
    column_labels=[string.(accounts); "Total"],
    row_labels=[io_label(Val(Symbol(side)), product); ["$p · $e" for (p, e) in energy]; "$(join(parts, " and ")) · rest"; "$(product)X"],
    stubhead_label="Source",
    format=format_output,
    shade=(data, i, j) -> data[i, j] === nothing ? nothing : abs(data[i, j]),
    shade_scale=max(scale, cell_tolerance))
  return (; accounts, table, totals = last.(rows))
end

"""Row names of a product's tables that are the same on both sides."""
overview_labels(product, parts) =
  ["$product · input-output"; ["$p · $e" for p in parts for e in energy_products(p)]; "$(join(parts, " and ")) · rest"; "$(product)X"]

"""Each row's total supply against its total use, first domestic and then imports, for all products."""
function overview_table(products, flows, imports)
  groups = [overview_labels(product, parts) for (product, parts) in products]
  labels = vcat(groups...)
  starts = cumsum([1; length.(groups)[1:end-1]])
  supply = vcat([flows[(product, "supply")].totals for (product, _) in products]...)
  use = vcat([flows[(product, "use")].totals for (product, _) in products]...)
  import_supply = vcat([imports[product].supply for (product, _) in products]...)
  import_use = vcat([imports[product].use_totals for (product, _) in products]...)
  values = [display_value(v) for v in hcat(supply, use, supply .- use, import_supply, import_use, import_supply .- import_use)]
  return report_table(values;
    column_labels=["Domestic supply", "Domestic use", "Domestic supply − use", "Import supply", "Import use", "Import supply − use"],
    row_labels=labels,
    row_group_labels=[s => string(product) for (s, (product, _)) in zip(starts, products)],
    stubhead_label="Source",
    format=format_output)
end

"""One report section: the table of `product` on `side`."""
function flow_section(side, product, parts, year, table)
  names = join(parts, " and ")
  who = side == "supply" ? "sellers" : "buyers"
  return report_section("Domestic $side of $product", ["Input-output and energy_money.csv" => table]; wide=true,
    description="Million euro in $year. The first row is $(io_label(Val(Symbol(side)), product)). Then domestic $side of each energy product in $names from energy_money.csv, and the domestic $side of $names in energy_money_rest.csv. $(product)X is the first row less all these rows. Columns are $who; Total sums each row over all $who. A dash means no flow. The column codes are at the bottom.")
end

"""Imports of `product` in one table. Supply is the single seller `import`; use is split on buyers and starts with
its total. Rows as in `flow_table`; the input-output supply is import qPurchaserUse_p_u_o summed over buyers."""
function import_table(product, parts, year)
  io = Dict(u => v for ((p, u, o, t), v) in qPurchaserUse_p_u_o if p == product && o == :import && t == year)
  money_supply = money_cells(year, "import", "supply")
  money_use = money_cells(year, "import", "use")
  rest_supply = rest_cells(year, "import", "supply", parts)
  rest_use = rest_cells(year, "import", "use", parts)
  @assert all(==(:import), (a for ((p, _, a), _) in money_supply if p in parts)) "energy_money.csv must have import as the only import seller"
  energy = [(p, e) for p in parts for e in energy_products(p)]
  buyers = ordered(
    Set(a for (a, v) in io if shown(v)) ∪
    Set(a for ((p, _, a), v) in money_use if p in parts && shown(v)) ∪
    Set(a for (a, v) in rest_use if shown(v)),
    [source_industry; final_uses],
  )
  @assert !isempty(buyers) "$year needs imports of $product."
  top_use = [get(io, a, 0.0) for a in buyers]
  supply_parts = [[get(money_supply, (p, e, :import), 0.0) for (p, e) in energy]; get(rest_supply, :import, 0.0)]
  use_parts = [[[get(money_use, (p, e, a), 0.0) for a in buyers] for (p, e) in energy];
               [[get(rest_use, a, 0.0) for a in buyers]]]
  supply = [sum(top_use); supply_parts; sum(top_use) - sum(supply_parts)]
  use = [[top_use]; use_parts; [top_use .- sum(use_parts)]]
  rows = [[s; sum(u); u] for (s, u) in zip(supply, use)]
  flows = [display_value(rows[r][j]) for r in eachindex(rows), j in eachindex(first(rows))]
  scale = maximum(abs, (v for v in flows[:, 3:end] if v !== nothing); init=0.0)
  table = report_table(flows;
    column_labels=["Supply · import"; "Use · total"; string.(buyers)],
    row_labels=["qPurchaserUse_p_u_o · $product · import"; ["$p · $e" for (p, e) in energy]; "$(join(parts, " and ")) · rest"; "$(product)X"],
    stubhead_label="Source",
    format=format_output,
    shade=(data, i, j) -> j <= 2 || data[i, j] === nothing ? nothing : abs(data[i, j]),
    shade_scale=max(scale, cell_tolerance))
  return (; accounts = buyers, table, supply, use_totals = sum.(use))
end

"""One report section: the import table of `product`."""
function import_section(product, parts, year, table)
  names = join(parts, " and ")
  return report_section("Imports of $product", ["Input-output and energy_money.csv" => table]; wide=true,
    description="Million euro in $year. The first row is import qPurchaserUse_p_u_o for $product; its supply is the sum over buyers. Then import supply and use of each energy product in $names from energy_money.csv, and the import supply and use of $names in energy_money_rest.csv. $(product)X is the first row less all these rows. Supply has one seller, import. Use · total sums the buyers to its right. A dash means no flow. The column codes are at the bottom.")
end

"""Write `model_julia/output/output_SupplyUse_NewEnergy.html` for the calibration year."""
function write_output_SupplyUse_NewEnergy()
  year = calibration_year
  products = [(:B, (:B05, :B06)), (:C19, (:C19,)), (:D, (:D,))]
  sides = ("supply", "use")
  flows = Dict((product, side) => flow_table(side, product, parts, year) for (product, parts) in products for side in sides)
  imports = Dict(product => import_table(product, parts, year) for (product, parts) in products)
  accounts = ordered(Set(vcat([f.accounts for f in [collect(values(flows)); collect(values(imports))]]...)), [source_industry; final_uses])
  legend = report_table(reshape([get(industry_label, a, get(final_use_name, a, string(a))) for a in accounts], :, 1);
    column_labels=["Name"], row_labels=string.(accounts), stubhead_label="Code")
  return write_html_report(joinpath(@__DIR__, "..", "output", "output_SupplyUse_NewEnergy.html"), [
    report_section("Overview", ["Total supply and total use" => overview_table(products, flows, imports)]; wide=true,
      description="Million euro in $year. Domestic columns are the Total column of the same row in the domestic supply and use tables below. The input-output row is qY_p_i for supply and domestic qPurchaserUse_p_u_o for use. Import columns are the supply and the use total of the same row in the import tables. A dash means zero."),
    [s for (product, parts) in products for s in [
      [flow_section(side, product, parts, year, flows[(product, side)].table) for side in sides];
      import_section(product, parts, year, imports[product].table)]]...,
    report_section("Lookup", ["Column codes" => legend]; wide=true,
      description="Seller and buyer codes for all the tables above."),
  ]; title="Supply and use of B, C19, and D",
    subtitle="Calibration year $year. This report checks the new split of B, C19 and D into energy products " *
      "(energy_money.csv and energy_money_rest.csv) against the input-output data. For each product, there is a " *
      "table for domestic supply, one for domestic use, and one for imports. The first row of each table is the " *
      "input-output data. The next rows are the energy products, then the money that the split did not place " *
      "(rest). The last row (BX, C19X, DX) is what is left. The overview compares total supply and use for each " *
      "row. Column codes are at the bottom.")
end

write_output_SupplyUse_NewEnergy()
