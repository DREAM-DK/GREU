# Write the PJ that each buyer gets and each seller gives in each money product.
# Read them from the energy money table and name buyers, sellers and products as the model does.
# Leave out money without PJ: the link follows only cells that carry energy.
include(joinpath(@__DIR__, "..", "Settings.jl"))
include(joinpath(@__DIR__, "..", "DataUtils.jl"))
include("InputOutputSettings.jl")
include("EnergyBalanceSettings.jl")

module EnergyIOLinkData

using CSV
using DataFrames
import ..DataUtils: long_format, read_cells
import ..EnergyBalanceSettings: energy_balance_data_dir, households

const energy_money_file = joinpath(@__DIR__, "..", "data", "energy_prices", "energy_money.csv")
const energy_balance_file = joinpath(energy_balance_data_dir, "energy_balance.csv")
const tolerance = 1e-9

# The money product that holds each product of the energy key.
const money_product = Dict("B05" => :B, "B06" => :B, "C19" => :C19, "D" => :D)

# Buyers and sellers that the energy account books under another name.
const account = Dict(:C => households, :X => :rest_of_world, :INV => :inventories, :import => :rest_of_world)

"""PJ by energy product, money product and buyer or seller, summed over origin."""
function pj_cells(money, side)
  rows = money[money.side .== side, :]
  cells = DataFrame(
    energy = Symbol.(rows.energy),
    product = [money_product[p] for p in rows.product],
    who = side == "use" ? Symbol.(rows.who) : [get(account, Symbol(w), Symbol(w)) for w in rows.who],
    year = rows.year,
    value = rows.pj,
  )
  return combine(groupby(cells, [:energy, :product, :who, :year]), :value => sum => :value)
end

"""
Check that the PJ add up to the energy account in every cell they cover.
The energy key leaves out inventories where PJ and money disagree in sign, so inventories are not checked.
"""
function assert_energy_account(cells, variable)
  energy_account = read_cells(energy_balance_file, variable)
  by_account = transform(cells, :who => ByRow(w -> get(account, w, w)) => :d)
  sums = combine(groupby(by_account, [:energy, :d, :year]), :value => sum => :value)
  gap = maximum(abs(r.value - get(energy_account, (r.energy, r.d, r.year), 0.0)) for r in eachrow(sums) if r.d != account[:INV])
  @assert gap < tolerance "$variable: the energy money's PJ differ from the energy account by $gap PJ"
  return nothing
end

function refresh_energy_io_link_data!(dir = energy_balance_data_dir)
  money = CSV.read(energy_money_file, DataFrame)
  use, supply = pj_cells(money, "use"), pj_cells(money, "supply")
  assert_energy_account(use, "qEUse_e_d")
  assert_energy_account(supply, "qESupply_e_d")
  CSV.write(joinpath(dir, "energy_io_link.csv"), vcat(
    long_format(:qEpj_e_p_u, use, [:energy, :product, :who, :year]),
    long_format(:qEpjSupply_e_p_d, supply, [:energy, :product, :who, :year]),
  ))
  return nothing
end

end # module

if abspath(PROGRAM_FILE) == abspath(@__FILE__)
  EnergyIOLinkData.refresh_energy_io_link_data!()
end
