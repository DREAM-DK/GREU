# Solve the DA labour productivity shock in standard and foreign closure, then write figure HTML and Excel.
# Output names use the date suffix in `output_suffix`. Does not write shock reports or parquet.
using XLSX
using SquareModels
import GREU: Settings, Time, loaded_module_by_name, base_model, ForeignClosure
import GREU.Government: vGovPrimaryBalance
import GREU.GovernmentExpenditure: vHhLumpSum
import GREU.GrowthInflationAdjustment: fv
import GREU.InputOutputSettings: industry_members
import GREU.LaborFee: rLaborFee_l_i, vLaborFeeBase
import GREU.Production: aProd, labor_l_i
import GREU.Time: T, tBase
import GREU.Log: @log_time

const model_modules = [loaded_module_by_name[name] for name in Settings.model_modules]
const output_suffix = "20251211"
const output_dir = joinpath(@__DIR__, "..", "Output", "ShockTables")
const figures_base_title =
    "DA-stød til arbejdskraftsproduktivitet og pris pr. beskæftiget efter type og branche. " *
    "Elasticiteter i produktionsfunktionen er fra GrønREFORM. Lump-sum lukning. Eksogene relative lønninger. " *
    "Ingen substitution mellem uddannelsesgrupper i offentlige tjenester."

Time.t1 = 2026
const t1 = Time.t1
const fee_base_dkk = 10_000
const dkk_per_eur = 7.46
const year = 2050
const include_capital_shock = false
const include_fee = true
const include_total_employment = true

include(joinpath(@__DIR__, "DAProductivityShockFigures.jl"))

da_file = XLSX.readxlsx(joinpath(@__DIR__, "data", "shock", "DA_data_NACE.xlsx"))
shock_sheet = da_file["Stød"][:]
@assert startswith(shock_sheet[1, 1], "NR_69_titel") && startswith(shock_sheet[1, 5], "NACE-kode") "Unexpected layout in columns A-E"
labor_type_name = Dict("videregående" => :tertiary, "faglært" => :skilled, "ufaglært" => :unskilled)
type_name = Dict(l => name for (name, l) in labor_type_name)
title_rows = filter(row -> !ismissing(row[1]) && !ismissing(row[5]), collect(eachrow(shock_sheet[2:end, :])))
code_of(row) = replace(row[5], "_" => "-")
titles_by_code = Dict(code => unique(strip(row[1]) for row in title_rows if code_of(row) == code)
                      for code in unique(code_of.(title_rows)))
industry_name(i) = join(unique(reduce(vcat, [titles_by_code[code] for code in industry_members[i]])), "; ") * " ($(i))"

function values_by_code(sheet)
  @assert startswith(sheet[1, 7], "AGGREGERET NACE") && startswith(sheet[1, 11], "NACE-kode") "Unexpected layout in columns G-K"
  rows = filter(row -> !any(ismissing, row[8:11]), collect(eachrow(sheet[2:end, :])))
  return Dict(
    (replace(row[11], "_" => "-"), labor_type_name[sheet[1, c]]) => Float64(row[c])
    for row in rows for c in 8:10
  )
end

shock_by_code = values_by_code(shock_sheet)
fee_by_code = values_by_code(da_file["Pris"][:])

function industry_average(by_code, l, i)
  live = filter(!=(0.0), [get(by_code, (code, l), 0.0) for code in industry_members[i]])
  return isempty(live) ? 0.0 : sum(live) / length(live)
end
industry_shock(l, i) = industry_average(shock_by_code, l, i)
industry_fee(l, i) = industry_average(fee_by_code, l, i)

function labor_fee_block()
  return base_model(model_modules) + loaded_module_by_name[:LaborFee].define_equations()
end

function block_for_closure(foreign::Bool)
  foreign || return labor_fee_block()
  closure = ForeignClosure.define_equations()
  return labor_fee_block() + closure
end

function calibrate_foreign_closure!(baseline, block)
  closure = ForeignClosure.define_equations()
  closure_calibration = ForeignClosure.define_calibration(closure)
  baseline[residuals(closure_calibration)] .= 0.0
  solve!(closure_calibration, baseline; replace_nothing=1.0)
  return nothing
end

function apply_shock!(baseline, block)
  scenario = copy(baseline)
  for (l, i) in labor_l_i
    scenario[aProd[l, i, t1:T]] .*= 1 + industry_shock(l, i)
    scenario[rLaborFee_l_i[l, i, t1:T]] .= industry_fee(l, i)
  end
  scenario[vLaborFeeBase[t1:T]] .= fee_base_dkk / dkk_per_eur / 1e6 / fv^(t1 - tBase)
  @endo_exo_swap! block begin
    vHhLumpSum[t1:T], vGovPrimaryBalance[t1:T]
  end
  @log_time solve!(block, scenario; start_values=baseline, run_test_constraints=false)
  return scenario
end

function closure_kwargs()
  return (; shock=industry_shock, fee=industry_fee, fee_base_dkk, year, industry_name, type_name,
          include_total_employment, include_fee, k_shock=include_capital_shock ? capital_shock : nothing)
end

function write_closure_outputs(tag::AbstractString, closure_label::AbstractString, baseline, scenario;
    write_html=true, write_xlsx=true, write_labor=true)
  prefix = "da_produktivitetsstoed_figures_$(tag)_$(output_suffix)"
  figures_title = "$(figures_base_title) $(closure_label)."
  kw = closure_kwargs()
  html_path = abspath(joinpath(output_dir, "$(prefix).html"))
  xlsx_path = abspath(joinpath(output_dir, "$(prefix).xlsx"))
  labor_path = abspath(joinpath(output_dir, "da_produktivitetsstoed_labor_types_$(tag)_$(output_suffix).html"))
  write_html && DAProductivityShockFigures.write_figures(html_path, baseline, scenario;
    shock_title=figures_title, kw...)
  write_html && println("HTML: ", html_path)
  write_xlsx && DAProductivityShockFigures.write_excel(xlsx_path, baseline, scenario; kw...)
  write_xlsx && println("XLSX: ", xlsx_path, " (", stat(xlsx_path).size, " bytes)")
  if write_labor
    DAProductivityShockFigures.write_labor_types(labor_path, baseline, scenario;
      shock_title=figures_title, type_name, years=t1:T)
    println("Labor HTML: ", labor_path)
  end
  return nothing
end

const closures = (
  (false, "standard", "Standardlukning"),
  (true, "udland", "Udlandslukning"),
)
only_tag = length(ARGS) >= 1 ? lowercase(ARGS[1]) : nothing
only_xlsx = any(a -> lowercase(a) == "xlsx", ARGS)
only_html = any(a -> lowercase(a) == "html", ARGS)
write_all = !only_xlsx && !only_html

for (foreign, tag, closure_label) in closures
  only_tag !== nothing && tag != only_tag && continue
  block = block_for_closure(foreign)
  baseline = load(joinpath(@__DIR__, "..", "Output", "baseline.parquet"), block.model)
  foreign && @log_time "foreign closure calibration ($tag)" calibrate_foreign_closure!(baseline, block)
  scenario = @log_time "DA shock solve ($tag)" apply_shock!(baseline, block)
  @log_time "figures ($tag)" write_closure_outputs(tag, closure_label, baseline, scenario;
    write_html=write_all || only_html, write_xlsx=write_all || only_xlsx, write_labor=write_all)
end