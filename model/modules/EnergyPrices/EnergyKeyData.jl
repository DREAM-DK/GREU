# Build the energy key from DST-files (energy_and_emissions.xlsx, 2020 only):
# a price per GJ in EUR for each energy product in B05, B06, C19 and D and each type of
# buyer or seller, split into basic price, margins, taxes and VAT.
# A type with too little energy behind it gets the average of all buyers.

module EnergyKeyData

using CSV
using DataFrames
import XLSX

const energy_prices_data_dir = joinpath(@__DIR__, "..", "..", "data", "energy_prices")
const dst_file = joinpath(energy_prices_data_dir, "energy_and_emissions.xlsx")
const dkk_per_eur = 7.45
const min_pj = 0.05  # a type needs this much energy behind it for a price of its own

# Energy products in each money product, and the DST-file product that prices them.
# Gas follows its seller: bulk gas lies in B06, grid gas in D.
const priced_by = [
  (product = :B05, energy = :P08, dst = "coal"),
  (product = :B05, energy = :P09, dst = "coal"),
  (product = :B06, energy = :P12, dst = "crude"),
  (product = :B06, energy = :P13, dst = "natgas_extraction"),
  (product = :C19, energy = :P11, dst = "coal"),
  (product = :C19, energy = :P14, dst = "gasol_transp"),
  (product = :C19, energy = :P15, dst = "jet_petro"),
  (product = :C19, energy = :P16, dst = "other_oil"),
  (product = :C19, energy = :P17, dst = "diesel_transp"),
  (product = :C19, energy = :P18, dst = "other_oil"),
  (product = :C19, energy = :P19, dst = "other_oil"),
  (product = :C19, energy = :P20, dst = "refin_gas"),
  (product = :C19, energy = :P21, dst = "semi_refin_oil"),
  (product = :C19, energy = :P24, dst = "liq_biofuel"),
  (product = :D, energy = :P10, dst = "natgas_incl_biongas"),
  (product = :D, energy = :P13, dst = "natgas_incl_biongas"),
  (product = :D, energy = :P25, dst = "biogas"),
  (product = :D, energy = :P26, dst = "electricity"),
  (product = :D, energy = :P27, dst = "district_heat"),
]

# DST-files' flows and the type of buyer or seller that each one gives.
const flow_type = [
  "cons_hh" => :households,
  "cons_inter" => :industries,
  "export" => :exports,
  "invent_change" => :inventories,
  "production" => :domestic,
  "import" => :imports,
]
const buyer_types = [:households, :industries, :exports]
const components = [:basic, :ws_marg, :ret_marg, :mvs_marg, :ener_tax, :co2_tax, :so2_tax, :nox_tax, :pso_tax, :vat]

"""DST-files' energy flows that have a type. Missing money is zero."""
function read_dst()
  df = DataFrame(XLSX.readtable(dst_file, "ems_energy"))
  @assert all(==(2020), df.year) "DST-filerne's energy sheet should hold 2020 only"
  df = df[in.(df.flow, Ref(first.(flow_type))), [:flow; :product; :pj; components]]
  df.type = getindex.(Ref(Dict(flow_type)), df.flow)
  df[!, components] = coalesce.(df[!, components], 0.0)
  return df
end

"""PJ and money (bn DKK) summed by the given columns."""
sum_flows(df, by) = combine(groupby(df, by), [:pj; components] .=> sum; renamecols = false)

has_own_price(::Nothing) = false
has_own_price(sums) = abs(sums.pj) >= min_pj && sums.basic * sums.pj > 0

"""One row of the key: the type's own prices, or the buyers' average if it has too little energy."""
function key_row(p, type, own, buyers)
  sums = has_own_price(own) ? own : buyers
  return (; p.product, p.energy, type, dst_product = p.dst, source = has_own_price(own) ? "own" : "all buyers",
    pj_2020 = sums.pj, (c => 1000 * sums[c] / sums.pj / dkk_per_eur for c in components)...)  # bn DKK per PJ is 1,000 DKK per GJ
end

function refresh_energy_key_data!(dir = energy_prices_data_dir)
  dst = read_dst()
  own = Dict((r.product, r.type) => r for r in eachrow(sum_flows(dst, [:product, :type])))
  buyers = Dict(r.product => r for r in eachrow(sum_flows(dst[in.(dst.type, Ref(buyer_types)), :], :product)))
  key = DataFrame([key_row(p, type, get(own, (p.dst, type), nothing), buyers[p.dst]) for p in priced_by for type in last.(flow_type)])
  @assert all(>(0), key.basic) "every basic price in the key must be positive"
  CSV.write(joinpath(dir, "energy_key.csv"), key)
  return nothing
end

end # module

if abspath(PROGRAM_FILE) == abspath(@__FILE__)
  EnergyKeyData.refresh_energy_key_data!()
end
