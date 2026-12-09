# Compare qMarginBundle_p_u and vntProduct_p_u with energy_margins_taxes.csv.
# For each of B, C19 and D, margins first and then taxes: the sum in mio EUR, the sum
# relative to use, the components in mio EUR, and the components relative to use.
# Use is domestic plus import on the use side. The first row is the input-output series.
# Then each energy product and component, the rest, and the residual (BX, C19X, DX).
# A row of zeros is left out. Columns are buyers.
# Read the cells only. Do not solve or change them.

isdefined(@__MODULE__, :DataUtils) || include(joinpath(@__DIR__, "..", "DataUtils.jl"))
isdefined(@__MODULE__, :InputOutputSettings) || include(joinpath(@__DIR__, "..", "modules", "InputOutputSettings.jl"))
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
const margin_tax_dir = joinpath(@__DIR__, "..", "data", "energy_prices")
const carried_margins = read_cells(joinpath(input_output_data_dir, "input_output_margins.csv"), "qMarginBundle_p_u")
const carried_taxes = read_cells(joinpath(input_output_data_dir, "input_output_net_product_tax.csv"), "vntProduct_p_u")
const margin_tax_key = CSV.read(joinpath(margin_tax_dir, "energy_key.csv"), DataFrame)
const margin_tax_split = CSV.read(joinpath(margin_tax_dir, "energy_margins_taxes.csv"), DataFrame)
const margin_tax_rest = CSV.read(joinpath(margin_tax_dir, "energy_margins_taxes_rest.csv"), DataFrame)
const purchaser_use = read_cells(joinpath(input_output_data_dir, "input_output_purchaser_use.csv"), "qPurchaserUse_p_u_o")
const buyer_money = CSV.read(joinpath(margin_tax_dir, "energy_money.csv"), DataFrame)
const buyer_money_rest = CSV.read(joinpath(margin_tax_dir, "energy_money_rest.csv"), DataFrame)

const margin_components = [:ws_marg, :ret_marg, :mvs_marg]
const tax_components = [:ener_tax, :co2_tax, :so2_tax, :nox_tax, :pso_tax, :vat]
const money_products = [(:B, (:B05, :B06)), (:C19, (:C19,)), (:D, (:D,))]

const use_name = Dict(
  :C => "Household consumption",
  :G => "Government consumption",
  :X => "Exports",
  :K => "Fixed investment",
  :INV => "Change in inventories",
)

sym(value) = Symbol(String(value))

"""Keep the settings order, then any code the settings do not list."""
function code_order(codes, preferred)
  known = [code for code in preferred if code in codes]
  rest = sort([code for code in codes if code ∉ preferred])
  return [known; rest]
end

"""Energy products of one money product: the energy key's order, then any code the key does not list."""
function energy_list(product, present)
  known = Symbol.(unique(margin_tax_key.energy[margin_tax_key.product .== string(product)]))
  extra = sort([e for e in present if e ∉ known])
  return [known; extra]
end

"""One layer of energy_margins_taxes.csv in one year, keyed by product, energy product, buyer and component."""
function split_cells(layer, year)
  df = margin_tax_split[(margin_tax_split.year .== year) .& (margin_tax_split.layer .== string(layer)), :]
  cells = Dict{NTuple{4,Symbol},Float64}()
  for r in eachrow(df)
    key = (sym(r.product), sym(r.energy), sym(r.who), sym(r.component))
    @assert !haskey(cells, key) "energy_margins_taxes.csv has more than one $key cell in $year"
    @assert isfinite(r.value) "energy_margins_taxes.csv must be finite"
    cells[key] = r.value
  end
  return cells
end

"""energy_margins_taxes_rest.csv for one layer, year and money products, summed by buyer over products and reasons."""
function rest_by_buyer(layer, year, parts)
  df = margin_tax_rest[(margin_tax_rest.year .== year) .& (margin_tax_rest.layer .== string(layer)) .&
    in.(sym.(margin_tax_rest.product), Ref(parts)), :]
  isempty(df) && return Dict{Symbol,Float64}()
  sums = combine(groupby(df, :who), :value => sum => :value)
  return Dict(sym(r.who) => r.value for r in eachrow(sums))
end

"""qMarginBundle_p_u or vntProduct_p_u for one product and year, keyed by buyer."""
io_by_buyer(cells, product, year) = Dict(u => v for ((p, u, t), v) in cells if p == product && t == year)

"""qPurchaserUse_p_u_o summed over domestic and import, keyed by buyer."""
function product_use(product, year)
  cells = Dict{Symbol,Float64}()
  for ((p, u, o, t), v) in purchaser_use
    p == product && t == year || continue
    @assert o in (:domestic, :import) "qPurchaserUse_p_u_o has an origin other than domestic or import"
    cells[u] = get(cells, u, 0.0) + v
  end
  return cells
end

"""energy_money.csv use summed over domestic and import, keyed by product, energy product and buyer."""
function energy_use(year)
  df = buyer_money[(buyer_money.year .== year) .& (buyer_money.side .== "use"), :]
  @assert all(in(("domestic", "import")), string.(unique(df.origin))) "energy_money.csv use has an origin other than domestic or import"
  cells = Dict{NTuple{3,Symbol},Float64}()
  for r in eachrow(df)
    key = (sym(r.product), sym(r.energy), sym(r.who))
    @assert isfinite(r.value) "energy_money.csv must be finite"
    cells[key] = get(cells, key, 0.0) + r.value
  end
  return cells
end

"""energy_money_rest.csv use summed over domestic and import, products and reasons, keyed by buyer."""
function rest_use(year, parts)
  df = buyer_money_rest[(buyer_money_rest.year .== year) .& (buyer_money_rest.side .== "use") .&
    in.(sym.(buyer_money_rest.product), Ref(parts)), :]
  isempty(df) && return Dict{Symbol,Float64}()
  @assert all(in(("domestic", "import")), string.(unique(df.origin))) "energy_money_rest.csv use has an origin other than domestic or import"
  sums = combine(groupby(df, :who), :value => sum => :value)
  return Dict(sym(r.who) => r.value for r in eachrow(sums))
end

visible(value) = abs(value) > cell_tolerance
show_cell(value) = visible(value) ? value : nothing
format_cell(::Nothing) = "—"
format_cell(value::Real) = @sprintf("%.1f", value)
show_rate(::Nothing) = nothing
show_rate(value::Real) = abs(value) < cell_tolerance ? nothing : value
format_rate(::Nothing) = "—"
format_rate(value::Real) = @sprintf("%.1f%%", 100 * value)
code_name(code) = get(industry_label, code, get(use_name, code, string(code)))

"""Amount over use for each buyer, and the sum of amounts over the sum of use."""
function rate_of(level, use)
  cells = [visible(u) ? x / u : nothing for (x, u) in zip(level, use)]
  den = sum(use)
  return show_rate.([cells; visible(den) ? sum(level) / den : nothing])
end

# ============================================================================
# Table
# ============================================================================
"""One product: the input-output row, each energy product and component, the rest, and the residual.
A row in which every cell is zero is left out. Columns are buyers.
`uses` divides each row by its use: the product by qPurchaserUse_p_u_o, an energy product by
energy_money.csv, and the rest by energy_money_rest.csv. Each use sums domestic and import."""
function decomposition_table(io, series, kind, components, split, product, parts, year; uses=nothing, summed=false)
  rest = rest_by_buyer(kind, year, parts)
  io_row = io_by_buyer(io, product, year)
  present = Dict(p => Set(e for ((q, e, _, _), _) in split if q == p) for p in parts)
  accounts = code_order(
    Set(a for (a, v) in io_row if visible(v)) ∪
    Set(a for (a, v) in rest if visible(v)) ∪
    Set(a for ((p, _, a, _), v) in split if p in parts && visible(v)),
    [source_industry; final_uses],
  )
  @assert !isempty(accounts) "$year needs a buyer of $product in $series or energy_margins_taxes.csv"
  detail = [(p, e, c) for p in parts for e in energy_list(p, present[p]) for c in components]
  top = [get(io_row, a, 0.0) for a in accounts]
  detail_rows = [[get(split, (p, e, a, c), 0.0) for a in accounts] for (p, e, c) in detail]
  if summed
    pairs = unique((p, e) for (p, e, _) in detail)
    detail_rows = [reduce(.+, [detail_rows[i] for i in eachindex(detail) if (detail[i][1], detail[i][2]) == (p, e)]) for (p, e) in pairs]
    detail_labels = ["$p · $e" for (p, e) in pairs]
    detail_keys = pairs
  else
    detail_labels = ["$p · $e · $c" for (p, e, c) in detail]
    detail_keys = [(p, e) for (p, e, _) in detail]
  end
  rest_row = [get(rest, a, 0.0) for a in accounts]
  placed = reduce(.+, detail_rows; init=zeros(length(accounts))) .+ rest_row
  block = [[top]; detail_rows; [rest_row]; [top .- placed]]
  labels = ["$series · $product"; detail_labels; "$(join(parts, " and ")) · rest"; "$(product)X"]
  if uses === nothing
    kept = [(label, [row; sum(row)]) for (label, row) in zip(labels, block) if any(visible, row)]
    @assert !isempty(kept) "$year needs a non-zero row for $series · $product"
    labels, rows = first.(kept), last.(kept)
    flows = [show_cell(rows[r][j]) for r in eachindex(rows), j in eachindex(first(rows))]
    format = format_cell
  else
    top_use = [get(uses.product, a, 0.0) for a in accounts]
    detail_use = [[get(uses.energy, (p, e, a), 0.0) for a in accounts] for (p, e) in detail_keys]
    rest_use_row = [get(uses.rest, a, 0.0) for a in accounts]
    pair_use = [[get(uses.energy, (p, e, a), 0.0) for a in accounts] for (p, e) in unique(detail_keys)]
    residual_use = top_use .- reduce(.+, pair_use; init=zeros(length(accounts))) .- rest_use_row
    use_block = [[top_use]; detail_use; [rest_use_row]; [residual_use]]
    kept = [(label, rate_of(level, use)) for (label, level, use) in zip(labels, block, use_block) if any(visible, level)]
    @assert !isempty(kept) "$year needs a non-zero row for $series · $product relative to use"
    labels, rows = first.(kept), last.(kept)
    flows = [rows[r][j] for r in eachindex(rows), j in eachindex(first(rows))]
    format = format_rate
  end
  scale = maximum(abs, (v for v in flows[:, 1:end-1] if v !== nothing); init=0.0)
  table = report_table(flows;
    column_labels=[string.(accounts); "Total"],
    row_labels=labels,
    stubhead_label="Source",
    format,
    shade=(data, i, j) -> data[i, j] === nothing ? nothing : abs(data[i, j]),
    shade_scale=max(scale, cell_tolerance))
  return (; accounts, table)
end

"""Write `model_julia/output/output_EnergyMarginsTaxes.html` for the calibration year."""
function write_output_EnergyMarginsTaxes()
  year = calibration_year
  layers = [
    (title="Margins", kind=:margins, series="qMarginBundle_p_u", io=carried_margins, components=margin_components,
      split=split_cells(:margins, year), component_text="ws_marg (wholesale), ret_marg (retail) and mvs_marg (motor trade)"),
    (title="Taxes", kind=:taxes, series="vntProduct_p_u", io=carried_taxes, components=tax_components,
      split=split_cells(:taxes, year), component_text="ener_tax, co2_tax, so2_tax, nox_tax, pso_tax and vat"),
  ]
  for layer in layers
    seen = Set(c for ((_, _, _, c), _) in layer.split)
    @assert seen ⊆ Set(layer.components) "energy_margins_taxes.csv has an unknown $(layer.title) component"
  end
  energy_cells = energy_use(year)
  sections = []
  accounts = Symbol[]
  for layer in layers
    for (product, parts) in money_products
      for summed in (true, false)
        for relative in (false, true)
          uses = relative ? (product=product_use(product, year), energy=energy_cells, rest=rest_use(year, parts)) : nothing
          table = decomposition_table(layer.io, layer.series, layer.kind, layer.components, layer.split, product, parts, year; uses, summed)
          append!(accounts, table.accounts)
          names = join(parts, " and ")
          sum_note = summed ? ", sum of components" : ""
          title = (relative ? "$(layer.title) of $product relative to use" : "$(layer.title) of $product") * sum_note
          rows = summed ? "each energy product in $names, the sum of $(layer.component_text)" : "each energy product in $names and each of $(layer.component_text)"
          description = relative ?
            "Percent of use in $year. Use sums domestic and import. The product row divides $(layer.series) by qPurchaserUse_p_u_o. An energy-product row divides the amount by that product's use in energy_money.csv. Rows are $rows. Rest divides energy_margins_taxes_rest.csv by the use in energy_money_rest.csv. $(product)X divides the residual amount by the residual use. Total divides the sum of the amounts by the sum of use. A row of zeros is left out. A dash means no flow, or no use. The column codes are at the bottom." :
            "Million euro in $year. The first row is $(layer.series) for $product when that row is not zero. The next rows are energy_margins_taxes.csv: $rows. Rest is energy_margins_taxes_rest.csv. $(product)X is the first row less these rows. A row of zeros is left out. Columns are buyers. Total sums each row. A dash means no flow. The column codes are at the bottom."
          push!(sections, report_section(title, ["$(layer.series) and energy_margins_taxes.csv" => table.table]; wide=true, description))
        end
      end
    end
  end
  codes = code_order(Set(accounts), [source_industry; final_uses])
  legend = report_table(reshape([code_name(code) for code in codes], :, 1);
    column_labels=["Name"], row_labels=string.(codes), stubhead_label="Code")
  push!(sections, report_section("Lookup", ["Column codes" => legend]; wide=true,
    description="Buyer codes for the tables above."))
  return write_html_report(joinpath(@__DIR__, "..", "output", "output_EnergyMarginsTaxes.html"), sections;
    title="Margins and product taxes of the energy products",
    subtitle="Calibration year $year. Margins and taxes of B, C19 and D, in million euro and as a percent of use, " *
      "by component and with the components summed. Use is domestic plus import.")
end

write_output_EnergyMarginsTaxes()
