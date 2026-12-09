# Split each buyer's margins and net product taxes on B05, B06, C19 and D into energy products and
# components, as in the energy key: margins by trade (wholesale, retail, motor trade), taxes by kind
# (energy, CO2, SO2, NOx, PSO, VAT). The start is the key's rate per GJ times the buyer's PJ. GRAS then
# meets each buyer's total and keeps the signs. No origin: the margin and tax tables have none.

include(joinpath(@__DIR__, "..", "..", "Settings.jl"))
include(joinpath(@__DIR__, "..", "..", "DataUtils.jl"))
include(joinpath(@__DIR__, "..", "Balancing.jl"))

module EnergyMarginsTaxesData

using CSV
using DataFrames
import ..Settings: first_data_year, calibration_year
import ..DataUtils: read_cells
import ..Balancing

const data_dir = joinpath(@__DIR__, "..", "..", "data")
const energy_prices_data_dir = joinpath(data_dir, "energy_prices")
const tolerance = 1e-9
const gras_options = Balancing.OptimizeGRASOptions(tol = 1e-6)
const components = (margins = [:ws_marg, :ret_marg, :mvs_marg], taxes = [:ener_tax, :co2_tax, :so2_tax, :nox_tax, :pso_tax, :vat])
const buyer_type = Dict(:C => :households, :X => :exports, :INV => :inventories)

# ============================================================================
# Read data
# ============================================================================
function read_inputs()
  io = joinpath(data_dir, "input_output")
  prices = joinpath(energy_prices_data_dir, "energy_prices.csv")
  key = CSV.read(joinpath(energy_prices_data_dir, "energy_key.csv"), DataFrame)
  money = CSV.read(joinpath(energy_prices_data_dir, "energy_money.csv"), DataFrame)
  bought = combine(groupby(money[money.side .== "use", :], [:product, :year, :energy, :who]), :value => sum => :basic, :pj => sum => :pj)
  return (;
    rate = Dict((Symbol(r.product), Symbol(r.energy), Symbol(r.type), k) => r[k] for r in eachrow(key) for k in [components.margins; components.taxes]),
    bought = transform!(bought, [:product, :energy, :who] .=> ByRow(Symbol); renamecols = false),
    totals = (
      margins = merge(read_cells(joinpath(io, "input_output_margins.csv"), "qMarginBundle_p_u"), read_cells(prices, "qMarginBundleB_p_u")),
      taxes = merge(read_cells(joinpath(io, "input_output_net_product_tax.csv"), "vntProduct_p_u"), read_cells(prices, "vntProductB_p_u")),
    ),
    env = read_cells(prices, "vtEnergy_x_d"),
  )
end

# ============================================================================
# Split
# ============================================================================
converged(info) = info.status == Balancing.EGrasStatus.Ok && info.iterations > 0

"""Split the margins or the taxes (layer) of money product p in year t over each buyer's energy products and
components. A buyer's total with no start cell of its sign cannot be met, and it is not energy."""
function split_layer(data, layer, p, t)
  totals = Dict(u => v for ((q, u, y), v) in data.totals[layer] if (q, y) == (p, t) && abs(v) > tolerance)
  bought = data.bought[(data.bought.product .== p) .& (data.bought.year .== t), :]
  start = [(who = b.who, energy = b.energy, component = k, value = data.rate[(p, b.energy, get(buyer_type, b.who, :industries), k)] * b.pj)
           for b in eachrow(bought) if haskey(totals, b.who) for k in components[layer]]
  start = [c for c in start if c.value != 0]
  reachable = Set(c.who for c in start if sign(c.value) == sign(totals[c.who]))
  rest = [(product = p, year = t, layer = layer, who = u,
           reason = any(c.who == u for c in start) ? "cells of the other sign only" : "no PJ or no rate", value = v) for (u, v) in totals if !(u in reachable)]
  start = [c for c in start if c.who in reachable]
  isempty(start) && return DataFrame(), rest
  buyers = collect(reachable)
  input1 = Balancing.OptimizeGRASInput1(dims = [string.(getfield.(start, :who)), string.(getfield.(start, :energy)), string.(getfield.(start, :component))],
    value = getfield.(start, :value))
  input2 = Balancing.OptimizeGRASInput2(dim = fill(1, length(buyers)), element = string.(buyers), value = [totals[u] for u in buyers])
  out = Balancing.gras(input1, input2, nothing, nothing, gras_options)
  @assert converged(out.info) "GRAS failed for $layer $p $t: $(out.info.status), $(out.info.iterations) iterations, worst $(out.info.worst_name)"
  return DataFrame(product = p, year = t, layer = layer, energy = getfield.(start, :energy), who = getfield.(start, :who),
    component = getfield.(start, :component), value = out.value), rest
end

# ============================================================================
# Check and prices
# ============================================================================
"""Energy taxes (CO2 included) and CO2 taxes per payer: the split against Eurostat's environmental tax account.
PSO stays out: the account counts the tariff paid, the split carries PSO net of the support."""
function tax_check(data, taxes)
  kinds = (energy = (:ener_tax, :co2_tax), co2 = (:co2_tax,))
  rows = [(tax = x, payer = r.who == :C ? :households : r.who, year = r.year, value = r.value) for r in eachrow(taxes) for x in keys(kinds) if r.component in kinds[x]]
  split = combine(groupby(DataFrame(rows), [:tax, :payer, :year]), :value => sum => :split)
  account = DataFrame([(tax = x, payer = u, year = t, account = v) for ((x, u, t), v) in data.env])
  check = coalesce.(outerjoin(account, split, on = [:tax, :payer, :year]), 0.0)
  check.difference = check.account .- check.split
  return sort!(check, [:tax, :payer, :year])
end

"""Basic value over both origins, margins and taxes per buyer and energy product, and the purchaser price per GJ."""
function purchaser_prices(data, cells)
  layers = unstack(combine(groupby(cells, [:product, :year, :energy, :who, :layer]), :value => sum => :value), :layer, :value)
  prices = coalesce.(leftjoin(data.bought, layers, on = [:product, :year, :energy, :who]), 0.0)
  prices.purchaser = prices.basic .+ prices.margins .+ prices.taxes
  prices.eur_per_gj = prices.purchaser ./ prices.pj
  return sort!(prices, [:product, :year, :energy, :who])
end

function refresh_energy_margins_taxes_data!(dir = energy_prices_data_dir)
  data = read_inputs()
  splits = [split_layer(data, layer, p, t) for layer in keys(components) for t in first_data_year:calibration_year for p in unique(data.bought.product)]
  cells = vcat(first.(splits)...)
  CSV.write(joinpath(dir, "energy_margins_taxes.csv"), cells)
  CSV.write(joinpath(dir, "energy_margins_taxes_rest.csv"), DataFrame(vcat(last.(splits)...)))
  CSV.write(joinpath(dir, "energy_tax_check.csv"), tax_check(data, cells[cells.layer .== :taxes, :]))
  CSV.write(joinpath(dir, "energy_purchaser_prices.csv"), purchaser_prices(data, cells))
  return nothing
end

end # module

if abspath(PROGRAM_FILE) == abspath(@__FILE__)
  EnergyMarginsTaxesData.refresh_energy_margins_taxes_data!()
end
