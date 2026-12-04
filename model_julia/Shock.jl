# Solve one shock scenario against the calibrated baseline and write its report.
# To create another experiment, copy this file and change the marked settings
# and shock definition below.
using SquareModels
import GREU: Settings, Time, loaded_module_by_name, base_model, InputOutput
import GREU.Time: T
import GREU.Log: @log_time

model_modules = [loaded_module_by_name[name] for name in Settings.model_modules]

# ==============================================================================
# Shock settings
# ==============================================================================
# Choose the first shocked year
t1 = Time.t1 = 2026

# Create residual variables before loading their calibrated values.
block = base_model(model_modules)
baseline = load(joinpath(@__DIR__, "..", "Output", "baseline.parquet"), block.model)

# ==============================================================================
# Shock definition
# ==============================================================================
scenario = copy(baseline)
# The import price of refined petroleum (C19) rises by 30% from t1.
scenario[InputOutput.pSupply_p_o[:C19,InputOutput.import_origin,t1:T]] .*= 1.3 # replace this line to shock another exogenous variable
@log_time solve!(block, scenario; start_values=baseline, run_test_constraints=false)

# Save the solved scenario. EnergyTechnologyLink.jl reads it.
unload(joinpath(@__DIR__, "..", "Output", "scenario.parquet"), scenario)

# Report settings
report_file = "shock_report.html"
tables_file = "c19_import_price_shock_tables.html"
shock_title = "C19 import price shock"
extra_figures = ()

# ==============================================================================
# Write one HTML report for the solved scenario.
# ==============================================================================
include("ShockReport.jl")
shock_report = ShockReport.write_report(
  joinpath(@__DIR__, "..", "Output", report_file), baseline, scenario;
  extra_figures,
  shock_title,
  periods=(t1-1):T,
)

# One styled HTML report with three tables: percentage deviation from baseline in 2050.
include("ShockTables.jl")
ShockTables.write_tables(
    joinpath(@__DIR__, "..", "Output", "ShockTables", tables_file),
    baseline, scenario;
    shock_title,
    year=2050
)

# ==============================================================================
# Energy technology check: baseline level in one year and % change in the shock.
# ==============================================================================
import GREU.EnergyTechnology as E
import GREU.InputOutput: pPurchaserUse_p_u, qY_i
import GREU.Intermediates: pM_m_i, qM_m_i
y, i, user, service = 2030, :iC10_12, :i10120, :process_normal
pct(v) = abs(baseline[v]) < 1e-8 ? 0.0 : round(100 * (scenario[v] / baseline[v] - 1); digits=3)
show_row(label, v) = println(rpad(label, 34), rpad(round(baseline[v]; digits=4), 14), "$(pct(v))%")

println("\n", rpad("", 34), rpad("baseline $y", 14), "shock")
show_row("Output $i", qY_i[i,y])
show_row("Energy price $i", pM_m_i[:energy,i,y])
show_row("Energy input $i", qM_m_i[:energy,i,y])
foreach(p -> show_row("Price of $p in $i", pPurchaserUse_p_u[p,i,y]), (:B, :C19, :D))
foreach(l -> show_row("Share of $l", E.rT_l_es_d[l,service,user,y]), E.technologies(service, user))
foreach(e -> (service, e, user) in E.energy_es_e_d && show_row("PJ of $e", E.qESE_es_e_d[service,e,user,y]), E.energy)
show_row("Marginal service price", E.pESMarg_es_d[service,user,y])
show_row("Average service price", E.pES_es_d[service,user,y])