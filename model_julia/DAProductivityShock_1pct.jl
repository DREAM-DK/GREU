# Raise labor productivity aProd by 1 percent for every labor type and industry from t1.
# Apply the calculated equipment shock. The share is 0.5, and the labour term is the same 1 percent.
# The loaded labour-productivity values are not used. The fee from sheet "Pris" stays commented out.
# Industry names come from data/shock/DA_data_NACE_augmenting_and_TFP.xlsx.
# Write the usual shock report and tables.
using XLSX
using SquareModels
import GREU: Settings, Time, loaded_module_by_name, base_model
import GREU.Capital: pK_k_i, qK_k_i
import GREU.Government: vGovPrimaryBalance
import GREU.GovernmentExpenditure: vHhLumpSum
import GREU.GrowthInflationAdjustment: fv
import GREU.InputOutput: industry_label
import GREU.InputOutputSettings: industry_members
import GREU.Labor: vWages_l_i
import GREU.LaborFee: rLaborFee_l_i, vLaborFeeBase
import GREU.Production: aProd, capital_k_i, labor_l_i
import GREU.ProductionSettings: labor_type
import GREU.Time: T, tBase
import GREU.Log: @log_time

model_modules = [loaded_module_by_name[name] for name in Settings.model_modules]

# ==============================================================================
# Shock settings
# ==============================================================================
# Choose the first shocked year
t1 = Time.t1 = 2026

# Fee base per person in DKK in the first shocked year. It grows with nominal growth after that.
fee_base_dkk = 10_000
dkk_per_eur = 7.46

# Create residual variables before loading their calibrated values.
block = base_model(model_modules) + loaded_module_by_name[:LaborFee].define_equations()
baseline = load(joinpath(@__DIR__, "..", "Output", "baseline.parquet"), block.model)

# ==============================================================================
# Shock definition
# ==============================================================================
da_file = XLSX.readxlsx(joinpath(@__DIR__, "data", "shock", "DA_data_NACE_augmenting_and_TFP.xlsx"))
shock_sheet = da_file["L_productivity"][:]
@assert startswith(shock_sheet[1, 1], "NR_69_titel") && startswith(shock_sheet[1, 5], "NACE-kode") "Unexpected layout in columns A-E"
labor_type_name = Dict("videregående" => :tertiary, "faglært" => :skilled, "ufaglært" => :unskilled)
type_name = Dict(l => name for (name, l) in labor_type_name)
# Danish NR69 titles from columns A and E. Several NR69 industries can share one leaf code.
title_rows = filter(row -> !ismissing(row[1]) && !ismissing(row[5]), collect(eachrow(shock_sheet[2:end, :])))
code_of(row) = replace(row[5], "_" => "-")
titles_by_code = Dict(code => unique(strip(row[1]) for row in title_rows if code_of(row) == code)
                      for code in unique(code_of.(title_rows)))
"""Danish titles of the member codes of industry `i`, then the model code."""
industry_name(i) = join(unique(reduce(vcat, [titles_by_code[code] for code in industry_members[i]])), "; ") * " ($(i))"
"""Values by leaf code and labor type from columns G-K. Skip the rows without a code or a value, like NACE U and the unnamed total."""
function values_by_code(sheet)
  @assert startswith(sheet[1, 7], "AGGREGERET NACE") && startswith(sheet[1, 11], "NACE-kode") "Unexpected layout in columns G-K"
  rows = filter(row -> !any(ismissing, row[8:11]), collect(eachrow(sheet[2:end, :])))
  # The source uses sut_detail_codes. The resolution members use the Eurostat leaf codes with a dash.
  return Dict(
    (replace(row[11], "_" => "-"), labor_type_name[sheet[1, c]]) => Float64(row[c])
    for row in rows for c in 8:10
  )
end
fee_sheet = da_file["Pris"][:]
fee_by_code = values_by_code(fee_sheet)

"""Average over the member codes with employees. A zero value marks a code without employees, like L68A."""
function industry_average(by_code, l, i)
  live = filter(!=(0.0), [get(by_code, (code, l), 0.0) for code in industry_members[i]])
  return isempty(live) ? 0.0 : sum(live) / length(live)
end
industry_fee(l, i) = industry_average(fee_by_code, l, i)
"""Share in the equipment-shock formula. It is 0.5 for every industry and labour type."""
industry_s(l, i) = 0.5
"""Uniform labour productivity increase in this run."""
applied_labor_shock(l, i) = 0.01

"""Finite baseline cell."""
function baseline_value(ref)
  x = baseline[ref]
  @assert x isa Real && isfinite(x) "$ref has no finite baseline value"
  return x
end
"""Wage bill, or zero when the industry does not employ that type."""
wage_bill(l, i) = (l, i) in labor_l_i ? baseline_value(vWages_l_i[l, i, t1]) : 0.0
"""Equipment user cost times equipment stock, or zero when the industry has no equipment."""
user_cost_equipment(i) = (:equipment, i) in capital_k_i ? baseline_value(pK_k_i[:equipment, i, t1]) * baseline_value(qK_k_i[:equipment, i, t1]) : 0.0
"""
Relative equipment-augmenting productivity shock by industry.
dθ^K/θ^K = sum_j (1 - s_j) * W_j * L_j * (dθ_j/θ_j) / (P^K * K).
The share s is 0.5 for every industry and labour type. dθ/θ is 1 percent for every type.
Output price P cancels. Wages and user-cost values are baseline levels in the first shocked year.
P^K K is the equipment user cost times the equipment stock. Structures are excluded.
The rate is missing when the industry has no equipment.
"""
function capital_shock(i)
  numerator = sum((1 - industry_s(l, i)) * wage_bill(l, i) * applied_labor_shock(l, i) for l in labor_type; init=0.0)
  denominator = user_cost_equipment(i)
  denominator > 0 && return numerator / denominator
  @assert !((:equipment, i) in capital_k_i) "Industry $i has equipment and a nonpositive user-cost value"
  return missing
end

capital_shock_industries = sort(unique(i for (_, i) in labor_l_i), by=string)
capital_columns = Any[
  string.(capital_shock_industries),
  [string(industry_label[i]) for i in capital_shock_industries],
  Union{Missing,Float64}[capital_shock(i) for i in capital_shock_industries],
]
capital_headers = ["industry", "name", "d_theta_K"]
for l in labor_type
  push!(capital_headers, "s_$l", "d_theta_$l", "wages_$l", "term_$l")
  push!(capital_columns,
    [industry_s(l, i) for i in capital_shock_industries],
    [applied_labor_shock(l, i) for i in capital_shock_industries],
    [wage_bill(l, i) for i in capital_shock_industries],
    [(1 - industry_s(l, i)) * wage_bill(l, i) * applied_labor_shock(l, i) for i in capital_shock_industries],
  )
end
push!(capital_headers, "user_cost_equipment")
push!(capital_columns, [user_cost_equipment(i) for i in capital_shock_industries])
# Review file for the calculated equipment rate. The same rate is applied to equipment.
capital_shock_file = joinpath(@__DIR__, "..", "Output", "da_1pct_capital_shock.xlsx")
mkpath(dirname(capital_shock_file))
XLSX.writetable(capital_shock_file, capital_columns, capital_headers; overwrite=true, sheetname="capital_shock")

scenario = copy(baseline)
for (l, i) in labor_l_i
  scenario[aProd[l, i, t1:T]] .*= 1 + 0.5*applied_labor_shock(l, i)
  # Fee share from sheet "Pris". Use in a later shock.
  # scenario[rLaborFee_l_i[l, i, t1:T]] .= industry_fee(l, i)
end
# Equipment productivity shock from the calculated rate. Structures stay out.
for (k, i) in capital_k_i
  k == :equipment || continue
  shock = capital_shock(i)
  @assert !ismissing(shock) && isfinite(shock) "Industry $i has equipment and no calculated equipment shock"
  scenario[aProd[:equipment, i, t1:T]] .*= 1 + shock
end
# Fee base per person. Use in a later shock.
# Million EUR in model units, which are growth- and inflation-adjusted to the base year.
# scenario[vLaborFeeBase[t1:T]] .= fee_base_dkk / dkk_per_eur / 1e6 / fv^(t1 - tBase)
# Hold the primary balance at baseline. A lump-sum transfer to households absorbs the change.
@endo_exo_swap! block begin
  vHhLumpSum[t1:T], vGovPrimaryBalance[t1:T]
end
@log_time solve!(block, scenario; start_values=baseline, run_test_constraints=false)

# Report settings
report_file = "da_1pct_shock_report.html"
tables_file = "da_1pct_shock_tables.html"
figures_file = "da_1pct_shock_figures.html"
figures_xlsx = "da_1pct_shock_figures.xlsx"
labor_types_file = "da_1pct_shock_labor_types.html"
shock_title = "1 percent labour productivity shock and the calculated equipment shock"
figures_title = "Stød på 1 pct. til arbejdskraftsproduktiviteten for alle arbejdskrafttyper og brancher, og det beregnede udstyrsstød med andel 0,5. Elasticiteter i produktionsfunktionen er fra GrønREFORM. Lump-sum lukning."

# ==============================================================================
# Write one HTML report for the solved scenario.
# ==============================================================================
include("ShockReport.jl")
shock_report = ShockReport.write_report(
  joinpath(@__DIR__, "..", "Output", report_file), baseline, scenario;
  shock_title,
  periods=(t1-1):T,
)

# One styled HTML report with six tables: the shock by industry and type, percentage
# deviations from baseline in 2050, and employment changes in persons.
# Then the same six tables as interactive bar charts in Danish, in the same order.
# The chart rows are also written as one Excel worksheet per chart.
# One more HTML file shows persons by labor type over time, and wage per person as lines.
# Industry and labor type names come from the shock sheet.
include("DAProductivityShockFigures.jl")
DAProductivityShockTables.write_tables(
    joinpath(@__DIR__, "..", "Output", "ShockTables", tables_file),
    baseline, scenario;
    shock=applied_labor_shock,
    shock_title,
    year=2050
)
# The fee charts stay out until the fee shock is applied.
# Set false to leave out the chart of total employment by labor type.
include_capital_shock = true
include_fee = false
include_total_employment = false
DAProductivityShockFigures.write_figures(
    joinpath(@__DIR__, "..", "Output", "ShockTables", figures_file),
    baseline, scenario;
    shock=applied_labor_shock,
    fee=industry_fee,
    fee_base_dkk,
    shock_title=figures_title,
    year=2050,
    industry_name,
    type_name,
    include_total_employment,
    include_fee,
    k_shock=include_capital_shock ? capital_shock : nothing,
)
DAProductivityShockFigures.write_excel(
    joinpath(@__DIR__, "..", "Output", "ShockTables", figures_xlsx),
    baseline, scenario;
    shock=applied_labor_shock,
    fee=industry_fee,
    fee_base_dkk,
    year=2050,
    industry_name,
    type_name,
    include_total_employment,
    include_fee,
    k_shock=include_capital_shock ? capital_shock : nothing,
)
# Persons by labor type over time, and wage per person for each type, in one HTML file.
DAProductivityShockFigures.write_labor_types(
    joinpath(@__DIR__, "..", "Output", "ShockTables", labor_types_file),
    baseline, scenario;
    shock_title=figures_title,
    type_name,
    years=t1:T,
)

# The government balance and its parts: shock less baseline, tables for chosen years and figures by year.
write_government_tables = true
government_table_years = [t1, 2030, 2040, 2050, 2060]
government_figure_years = t1:2065
if write_government_tables
  include("BaselineTables.jl")
  include("GovernmentTables.jl")
  GovernmentTables.write_tables(
    joinpath(@__DIR__, "..", "Output", "ShockTables", "da_1pct_shock_government_tables.html"), baseline;
    years=government_table_years, scenario, title="Government balance – $shock_title")
  GovernmentTables.write_figures(
    joinpath(@__DIR__, "..", "Output", "ShockTables", "da_1pct_shock_government_figures.html"), baseline;
    years=government_figure_years, scenario, title="Offentlig saldo – $figures_title")
end

unload(joinpath(@__DIR__, "..", "Output", "da_1pct_labor_productivity_shock.parquet"), scenario)
