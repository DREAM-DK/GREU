# Build the energy technology data from Louis's generic dummy data (Generic_dummy_data on GAMS main).
# Read the gdxdump CSVs of calibrate_Energy_technology_data_python.gdx and apply the rules of
# calib_energy_technologies.gms. Keep only the industry and purpose pairs in included_pairs.
# Hold the first and last data years constant outside the data years.
# Write money in million EUR, as in the CGE model. The GAMS data are in billion DKK.
include(joinpath(@__DIR__, "..", "Settings.jl"))

module EnergyTechnologyData

using CSV
using DataFrames
import ..Settings: calibration_year, terminal_year

const energy_technology_data_dir = joinpath(@__DIR__, "..", "data", "energy_technology")
const generic_data_dir = joinpath(energy_technology_data_dir, "generic")
const years = calibration_year:terminal_year

# GAMS industry and purpose pairs to include. Louis's list in calib_energy_technologies.gms has 28.
const included_pairs = [("10120", "process_normal")]

# Fixed values in Louis's rules.
const lifespan = 5
const discount_rate = 0.05
const base_capital_cost = 0.01                # Levelized capital cost per PJ of a data technology.
const split_threshold = 0.5                   # A technology with a larger potential is split into 4.
const split_cost_steps = [0.005, 0.01, 0.015] # Extra capital cost of the 3 new technologies in a split.
const electrification_cost_factors = [1.02, 1.04, 1.1, 1.2]
const electrification_potential = 0.1
const electricity = "Electricity"
const electricity_price_source = ("heating", "71000") # Price where an industry has no electricity price.

# Million EUR per billion DKK.
const money_unit = 1000 / 7.46

# ============================================================================
# Read the gdxdump CSVs
# ============================================================================
"""
Read one symbol. Every index is text, and Val is a number. GAMS writes Eps for a stored zero.
Drop zeros: the GDX file stores zero prices in years without data, such as 2019.
"""
function read_symbol(name, dir = generic_data_dir)
  df = CSV.read(joinpath(dir, "$name.csv"), DataFrame; types = String)
  df.Val = [value == "Eps" ? 0.0 : parse(Float64, value) for value in df.Val]
  df.t = parse.(Int, df.t)
  return filter(row -> row.Val != 0, df)
end

"""Value of a series in `year`, held at the first or last data year outside the data years."""
function value_in(series::Dict{Int,Float64}, year)
  first_year, last_year = extrema(keys(series))
  return series[clamp(year, first_year, last_year)]
end

"""Series by key, as a Dict from year to value."""
function by_key(df, key_columns)
  out = Dict{Tuple,Dict{Int,Float64}}()
  for row in eachrow(df)
    get!(Dict{Int,Float64}, out, Tuple(row[c] for c in key_columns))[row.t] = row.Val
  end
  return out
end

"""Lowercase a name and replace spaces and signs with _, such as "Natural gas incl. biongas" to natural_gas_incl_biongas."""
label(x) = strip(replace(lowercase(string(x)), r"[^a-z0-9]+" => "_"), '_')

# Value today of 1 per year for n years, with the first year not discounted (FiniteGeometricSeries in GAMS).
annuity(r, n) = (1 - (1 / (1 + r))^n) / (1 - 1 / (1 + r))

# ============================================================================
# Louis's rules
# ============================================================================
"""
Technologies of one industry and purpose in one year, as (name, potential, inputs, capital cost) with
inputs a Dict from fuel to PJ per PJ of service. Follows calib_energy_technologies.gms.
"""
function technologies(potential_data, input_data, price, d, es, year)
  techs = []
  for ((l, l_es, l_d), series) in potential_data
    (l_es, l_d) == (es, d) || continue
    potential = value_in(series, year)
    potential > 0 || continue
    inputs = Dict(e => value_in(s, year) for ((il, ies, e, id), s) in input_data if (il, ies, id) == (l, es, d))
    if potential > split_threshold
      # Split into 4 equal parts. The 3 new ones cost more.
      push!(techs, (label(l), potential / 4, inputs, base_capital_cost))
      for (k, step) in enumerate(split_cost_steps)
        push!(techs, ("$(label(l))_$(k + 1)", potential / 4, inputs, base_capital_cost + step))
      end
    else
      push!(techs, (label(l), potential, inputs, base_capital_cost))
    end
  end
  isempty(techs) && return techs

  # Electrification: electricity only, priced above the costliest technology in the data.
  unit_cost(t) = sum(uTE * price(e) for (e, uTE) in t[3]) + t[4]
  costliest = maximum(unit_cost, techs)
  for (k, factor) in enumerate(electrification_cost_factors)
    capital = max(0.001, costliest * factor - price(electricity))
    push!(techs, ("t_electrification_$k", electrification_potential, Dict(electricity => 1.0), capital))
  end
  return techs
end

# Investment and running cost that give the levelized capital cost, as in calib_energy_technologies.gms.
investment_cost(capital) = capital * annuity(discount_rate, lifespan) / (1 + 0.1 * annuity(discount_rate, lifespan))

# ============================================================================
# Write the model's long format
# ============================================================================
function refresh_energy_technology_data!(dir = energy_technology_data_dir)
  service_data = by_key(read_symbol("qES"), [:es, :d])
  price_data = by_key(read_symbol("pEpj_marg"), [:es, :e, :d])
  potential_data = by_key(read_symbol("sqTPotential_input"), [:l_input, :es, :d])
  input_data = by_key(read_symbol("uTE_input"), [:l_input, :es, :e, :d])

  # The model's long format: variable, indices and value.
  rows = DataFrame(variable = String[], indices = String[], value = Float64[])
  add(variable, keys, value) = push!(rows, (variable, join(keys, ","), value))

  for (d, es) in included_pairs, year in years
    user, service = "i$d", label(es)
    function price(e)
      key = haskey(price_data, (es, e, d)) ? (es, e, d) :
        e == electricity ? (electricity_price_source[1], e, electricity_price_source[2]) :
        error("No price for $e in $es, $d")
      return value_in(price_data[key], year)
    end

    add("qES_es_d", (service, user, year), value_in(service_data[(es, d)], year))
    add("pTK_d", (user, year), 1.0)
    techs = technologies(potential_data, input_data, price, d, es, year)
    @assert !isempty(techs) "No technologies for $d, $es"
    for (l, potential, inputs, capital) in techs
      add("rTPotential_l_es_d", (l, service, user, year), potential)
      add("uTI_l_es_d", (l, service, user, year), money_unit * investment_cost(capital))
      add("uTC_l_es_d", (l, service, user, year), money_unit * investment_cost(capital) / 10)
      for (e, uTE) in inputs
        add("uTE_l_es_e_d", (l, service, label(e), user, year), uTE)
      end
      if year == first(years)
        add("nTLife_l_es_d", (l, service, user), lifespan)
        add("rTDiscount_l_es_d", (l, service, user), discount_rate)
      end
    end
    for e in unique(e for t in techs for e in keys(t[3]))
      add("pEBase_es_e_d", (service, label(e), user, year), money_unit * price(e))
      add("tqE_es_e_d", (service, label(e), user, year), 0.0) # pEpj_marg includes taxes.
    end
  end

  mkpath(dir)
  CSV.write(joinpath(dir, "energy_technology.csv"), rows)
  return nothing
end

end # module

if abspath(PROGRAM_FILE) == abspath(@__FILE__)
  EnergyTechnologyData.refresh_energy_technology_data!()
end

EnergyTechnologyData.refresh_energy_technology_data!()