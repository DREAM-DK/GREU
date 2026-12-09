# Set the country, horizon, solver, and model module groups.
# Keep module load and equation use as separate lists.
module Settings

import SquareModels
import JuMP

const country_code = "DK"

const first_data_year = 2015
const base_year = 2019
const calibration_year = 2019
const terminal_year = 2075

# ============================================================================
# Module groups
# ============================================================================
const macro_accounting_modules = [
  :ModuleTemplate,

  :InputOutput,
  :FixedBasePriceAggregates,

  :SectorAccounts,
]

const macro_core_modules = [
  :ImportSubstitution,

  :FinancialIncome,
  :FinancialRevaluations,

  :Production,
  :Labor,
  # :Labor_exogenous_relative_wages,
  :Intermediates,
  :Capital,
  :Taxes,
  :IndustrySectors,

  :Pricing,

  :Households,
  :Government,
  :GovernmentRevenue,
  :GovernmentExpenditure,
  # FiscalRule pays the government surplus to households. Consumption then rises and exports fall in the baseline.
  # Without it, the flows stay near the base year, but government net financial assets rise without limit.
  # :FiscalRule,
  :Corporations,
  :RestOfWorld,

  :ConsumptionSavingsDecision,
  :ConsumptionGroups,

  :Exports,

  :SluggishScaling,
]

const macro_rigidity_modules = [
  :CapitalAdjustmentCosts,
  :PhillipsCurve,
  :ExportRigidity,
]

const green_transition_modules = [
  # :EnergyBalance,
  # :Emissions,
  :EnergyMarkets,
  # :EnergyTechnology
]

# Closures replace exogenous paths in a shock. A shock file adds their equations
# to the base model. Do not add them to model_modules.
const closure_modules = [
  :ForeignClosure,
]

# Shock scripts add the equations of these modules. The baseline does not use them.
const shock_modules = [
  :LaborFee,
]


# Loaded modules define variables, assign data, and set start values.
const loaded_modules = [
  macro_accounting_modules...,
  macro_core_modules...,
  # macro_rigidity_modules...,
  # green_transition_modules...,
  closure_modules...,
  shock_modules...,
]

# Model modules also add equations to the base model and calibration.
# Comment out a group to change the country or user preset.
model_modules::Vector{Symbol} = [
  macro_accounting_modules...,
  macro_core_modules...,
  # macro_rigidity_modules...,
  # green_transition_modules...,
]

# ============================================================================
# Solver
# ============================================================================
# JuMP `Model` configured as a square nonlinear system. Restart Julia after a solver change.
# GREU.__init__ passes the precompiled model back in, so the settings are set again in each session.

# SPADE (https://github.com/MartinBonde/SPADE.jl). The first solve in a session starts the solver.
# The dynamic calibration needs more than the default 100 trials; the time limit bounds the solve.
import SPADE
function square_model(model=SquareModels.square_model(SPADE.Optimizer; maxiters=1000))
  JuMP.set_time_limit_sec(model, 30 * 60)
  return model
end

# CONOPT4 through GAMS. Importing GAMS activates the SquareModels GAMS extension.
# import GAMS
# gams_system_dir() = dirname(something(Sys.which("gams"), "C:/GAMS/51/gams.exe"))
# function square_model(model=SquareModels.square_model(; gamsdir=gams_system_dir()))
#   GAMS.check_system_dir(JuMP.get_optimizer_attribute(model, "sysdir"))
#   JuMP.set_optimizer_attribute(model, "workdir", mktempdir())
#   JuMP.set_time_limit_sec(model, 10 * 60)
#   return model
# end

# CONOPT.jl.
# import CONOPT
# function square_model(model=SquareModels.square_model(CONOPT.Optimizer; lmmxsf=1))
#   JuMP.set_time_limit_sec(model, 5 * 60)
#   return model
# end

end
