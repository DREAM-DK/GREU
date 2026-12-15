# EU data — pilot evidence archive

Completed reconciliation pilots, the Sweden 2020 public-core package, and
background reference. **This file is history: append when a pilot finishes,
but do not look here for current status.**

- Current status, verdicts and next task → `docs/eu_data_mapping.md`
- Management-facing overview → `docs/EU_data_overview.xlsx`
- Non-specialist project overview → `docs/EU_data_roadmap.pdf`

Every number in this file is reproducible from the scripts in
`data/preprocessing/scripts/` and the reconciliation workbooks in
`data/preprocessing/data/`. Numbers here are the single source of truth for
pilot results — do not copy them into other documents; link to this file.

## What is in here

| Section | Date | One-line verdict |
|---|---|---|
| Architecture decision | 2026-07-30 | Coarse public-EU core + optional country detail layer |
| Sweden 2020 public core | 2026-07-30/31 | First non-Danish package; passes contract; 0 direct monetary cells |
| Review and decision record | 2026-07-31 | Two independent review passes; three scope questions resolved |
| Official Danish documentation | 2026-07-29 | `GREU data documentation.pdf` endorses the Eurostat route |
| Pilot 1 — FIGARO | 2026-07-29 | Aggregates match ≤0.1%; re-exports and NACE-L boundary differ |
| Pilot 2 — PEFA / air emissions | 2026-07-30 | Physical −0.611%; CH4/N2O gaps; 4 concordance errors found |
| Pilot 3 — JRC-IDEES | 2026-07-30 | Process envelope +3.05%; exact purposes still constructed |
| Pilot 4 — Union Registry / EUTL | 2026-07-30 | ETS totals reproduce; no PJ, so `in_ETS` stays open |
| Pilot 5 — monetary energy feasibility | 2026-07-30 | 0 of 862 rows source-complete; controls usable, cells not |
| Pilot 6 — PRODCOM / waste statistics | 2026-07-31 | Residuals are ≥98.5% and ≥85% non-energy money |
| Pilot 7 — employment | 2026-07-31 | Hours essentially exact; persons +3.52% concept gap |
| Emissions bridge (`env_ac_aibrid_r2`) | 2026-08-17 | Net residence adjustment ≤0.05% per gas; zero EU-27 gaps |
| Government finances (`gov_10a_main`) | 2026-08-17 | Number-exact except D41REC +0.62%; splits/PAL structural |
| Financial accounts (`nasa_10_f_bs`/`nf_tr`) | 2026-08-18 | Model never reads the Excel; F5 equity exact; pension move quantified (2,703.8 bn); EU-27 complete |
| Fixed assets (`nama_10_nfa_st` / `nama_10_a64_p5`) | 2026-08-18 | Net CRC number-exact (7,624.010 vs 7,624.016); GFCF 3-type totals exact; 24/28 clusters exact (decision 7); all 27 have net stocks |
| Non-energy emissions (`env_ac_ainah_r2` / `env_air_gge`) | 2026-08-19 | Load-bearing `qEmmxE`; F-gases exact; `ainah−energy` tautological for CH4/N2O; item 9 = two A01 gaps; all 27 A64 |
| Household consumption (`nama_10_co3_p3`) | 2026-08-19 | Load-bearing CES `c` nest; 3-digit uniquely identifies 3/12; food cluster and 1999 bev+tobacco pass; `cTou`=`OP_RES` exact; all 27 at 3-digit |
| PEFA as Julia build source | 2026-08-27 | 21 NACE sections = Julia A21 grain, no concordance; supply=use per activity to 0.3 TJ; absence ≠ zero; DK files hard coal under `P09` |
| Implicit energy prices | 2026-08-27 | 72.4 vs 290.2 kr./GJ industry/household; totals reproduce, basic/tax/VAT split does not; `TAX_FEE_LEV_CHRG` includes VAT |
| Branch `create_energy_IO_and_energybalance_in_values` reviewed | 2026-10-26 | Karl's unfinished NLP for energy in money; no usable numbers; three design points for Julia step 9 |
| PJ against money at A64 — Julia step 9a | 2026-10-26 | Gas belongs in `D`, not `B`; 251 cells / 12.2 PJ lose their money cell to forecast pruning; prices hold for `C19` and `D` end use only |
| The energy key by origin — DK 2015-2019 | 2026-11-27 | The joint form with origin balances all 20 table-years with no extra rule; Thomas Nyvang's method 14 of 20 (with a rule for coal) |
| Archived — gap-3 task record | 2026-08-07 | Full investment-split record, moved out of the live doc 2026-08-27; method locked, `qI_k_i` not a joint matrix |

## Architecture decision and first compatibility increment (2026-07-30)

The interface decision is now made: the EU version will use a **coarser
public-EU monetary-energy core**, with an **optional detailed country layer**.
The detailed layer is an auditable override, not an implicit use of Danish
shares. The first backwards-compatible implementation is in
`data/Modules/energy_money/`.

Runtime behavior:

- `country_detail` is the default. For `DK` it resolves to the exact legacy
  `energy_and_emissions.xlsx`, `io_energy_long_format.xlsx`,
  `EU_GR_data.gdx`, and output `data_DK.gdx`.
- `public_core` requires a complete generated package under
  `data/preprocessing/data/eu_core/<CC>/`. Missing artifacts fail before data
  construction; the code never falls back to Danish inputs.
- Both modes keep the existing workbook columns, GDX symbol names and domains.
  `read_data.py` now parameterizes only these three monetary-energy inputs and
  its generated country GDX. All unrelated inputs and transformations are
  unchanged.
- `data_from_GR.gms` accepts the generated GDX through the
  `energy_money_gdx` macro (default `data_DK.gdx`) for both `$gdxin` and the
  marginal-rate `execute_load`.

The package validates sheet names, required columns and unique keys. Its
optional materializer applies deterministic complete-row replacement on the
full energy and energy-IO keys, writes new workbooks with metadata and a hash
manifest, and never overwrites inputs. It deliberately does **not** merge GDX
internals: a selected country layer must provide one complete compatible
marginal-rate GDX containing `tEAFG_REmarg` and `tCO2_REmarg`.

Sweden 2020 now supplies the first complete package under this infrastructure.
It is a calibrated public-data construction, not a claim of direct cell
observation. The other non-energy Danish inputs in `read_data.py` still need
country parameterization, so this is not a full Sweden model run.


## Sweden 2020 — first accepted monetary-energy public core (2026-07-30)

### Acceptance status and reproducibility

**PASS for the monetary-energy compatibility boundary; not a full Sweden GREU
run.** Runtime artifacts are under `data/preprocessing/data/eu_core/SE/`:

- `energy_and_emissions.xlsx` (`ems_energy` first);
- `io_energy_long_format.xlsx` (`io` first);
- complete `EU_GR_data.gdx`;
- `energy_money_manifest.json` and provenance `README.md`.

Raw official deliveries are preserved under
`data/preprocessing/data/eu_core_raw/SE/2020/`. The downloader and builder are
`download_energy_money_public_core.py` and
`build_energy_money_public_core.py`. The latter passed deterministic table/GDX
record comparison, and `EnergyMoneyConfig(public_core, SE).validate()` plus all
10 focused tests pass. Both runtime workbooks have one header row, no merged
cells, unique keys and the required first sheet. No Danish production workbook,
allocation share, purpose share or marginal-tax GDX value is read; only
`metadata.xlsx` classifications define the existing compatibility vocabulary.

### Approved rules as implemented

1. **Industry.** The NACE A64↔GREU concordance is converted to connected
   components. Each whole component gets one representative GREU runtime label.
   No A64 observation is split among finer industries. Sweden's PEFA also
   reports a large part of transformation use only above A64; that difference
   is retained as `indu=res`, not distributed.
2. **Purpose.** Industrial use is `unspecified`. Direct PEFA household
   `HH_HEAT`, `HH_TRA` and `HH_OTH` become heating, transport and appliances.
   No Danish purpose weights, IDEES proxy or inferred `in_ETS` split is used.
3. **Physical account.** PEFA is the control. All selected P08–P27 products,
   renewable natural inputs N03/N04/N05/N07 and waste residuals R28/R29 are
   retained. Connected PEFA↔GREU product clusters prevent one public product
   being split across Danish-style product labels. Unmapped products and
   balance adjustments are named explicitly.
4. **Valuation.** Public gas/electricity components and Commission oil prices
   form initial product-family weights; PEFA PJ is the fallback. One-pass block
   calibration closes Sweden's `naio_10_cp16` CPA×user purchaser controls.
   `naio_10_cp15` supplies basic value, combined margin and net-product-tax
   wedges. Blocks with money but no matched physical quantity become explicit
   `monetary_residual_<CPA>` rows.
5. **Margins and duties.** Eurostat's combined `OTTM` is carried only in
   `ws_marg`/EAV; `ret_marg=mvs_marg=0`. The aggregate non-VAT SUT wedge is
   carried in `ener_tax`; `co2_tax=so2_tax=nox_tax=pso_tax=0`. This is a
   compatibility encoding, not observed wholesale detail or named legal taxes.
   `env_ac_taxind2` payer totals remain a secondary comparison with visible
   residuals because their concept differs from the SUT net product-tax wedge.
6. **VAT.** The exact TAXUD 2020 standard rate for Sweden (25%) is applied to
   non-recovering household purchaser values; business VAT is recoverable and
   exports are zero-rated in the incidence rule. Estimated VAT is capped by the
   SUT tax wedge. The legal-rate estimate, calibrated VAT and difference are
   separate audit columns; statutory rate is not called observed revenue.
7. **Purchaser value and marginal rates.** `purch` is the component identity,
   never an independent fill. `EU_GR_data.gdx` uses allocated average
   `ener_tax/PJ` as an explicit average=marginal assumption. Its
   `tCO2_REmarg` is complete but zero because there is no defensible separate
   product×user CO2 marginal rate. Public-core preprocessing skips the
   Danish-specific domain collapse and detailed-sector cloning.

### Quantitative Sweden result

- PEFA supply = use = **4,611.0794 PJ**.
- Maximum product supply/use residual: **5.68×10⁻14 PJ**.
- Purchaser value: **610.583 bn SEK**.
- Maximum component-identity residual: **7.11×10⁻15 bn SEK**.
- Maximum SUT purchaser-control residual: **2.84×10⁻14 bn SEK**.
- Direct monetary cells: **0**; nonzero modelled/calibrated use cells: **117**
  (was 177 before the 2026-07-31 residual-narrowing fix below reclassified
  many single-industry residual rows into shared `res` rows).
- Explicit PEFA reporting-detail/physical residual: **1,765.088 PJ**. This is
  mainly Sweden reporting transformation use above A64; it is not allocated to
  finer users.
- Explicit unmatched monetary residual (use side): **118.844 bn SEK**, down
  from 299.131 bn SEK (see the 2026-07-31 fix above). This records broad SUT
  CPA controls for which the selected PEFA product/user rows provide no
  defensible physical allocation — mostly `CPA_C16` (42.763 bn SEK, chiefly
  `export`), `CPA_E37-E39` (54.357 bn SEK, chiefly `residual:other_final_use`,
  `export` and government/`off`), `CPA_D` (13.199 bn SEK) and `CPA_C19`
  (3.155 bn SEK); all of it is `residual:other_final_use`/`export`/detailed-
  industry rows, i.e. genuinely non-energy CPA scope or national-accounts
  catch-all categories, not a reporting-detail gap. It is intentionally
  retained and must not be mistaken for measured energy expenditure.
- Explicit unmatched monetary residual (supply/producer side, newly exposed
  2026-07-31): **102.567 bn SEK** in `basic`-value terms — mainly the
  waste/sewerage industry's own broad `CPA_E37-E39` production control
  (60.156 bn SEK) versus its tiny physical waste-fuel byproduct. Previously
  invisible because the headline metric only read `purch`, which supply rows
  never populate; see `explicit_supply_side_monetary_residual_bn_SEK` in the
  manifest.
- The legal-rate household VAT estimate is **29.768 bn SEK**; calibrated VAT is
  **28.393 bn SEK**, leaving a visible **1.375 bn SEK** legal-rate/control
  difference. The allocated non-VAT SUT wedge is **48.508 bn SEK** for mapped
  industries versus **38.063 bn SEK** in the environmental-tax energy category,
  a **10.445 bn SEK** concept/control residual.
- Negative calibrated values occur in inventory-change rows because the
  published SUT inventory control is negative: six flagged basic-value rows sum
  to **−3.115 bn SEK**. They are retained and listed in the audit `anomalies`
  sheet; no negative value is silently clipped.
- Air-account data are audited but not allocated into runtime energy rows:
  `env_ac_ainah_r2` combines energy and process emissions, so product allocation
  would fabricate an energy/non-energy split. Runtime emissions are therefore
  zero in this monetary-core increment.
- **Found and fixed 2026-07-31 (independent verification audit):** `source_value()`
  could not distinguish "Eurostat reports a genuine zero" from "Eurostat has no
  row at all for this CPA code" — both silently produced `0.0` with no anomaly,
  because both sides of the affected identity were zero. This hid a real gap:
  `naio_10_cp15`/`naio_10_cp16` publish **no rows at all** for `CPA_B05`
  (coal/lignite family: P08/P09/P11) or `CPA_B06` (crude oil: P12/P13) for
  Sweden — **916.7847 PJ** (≈19.9% of Sweden's total energy) was valued at an
  unflagged zero. The builder now checks source-row existence per CPA
  explicitly, adds `cp15_has_source_rows`/`cp16_has_source_rows` columns to the
  `valuation_controls`/`user_controls` audit sheets, raises 4 new `ERROR`
  anomalies (2 CPAs × supply/use), and reports
  `unobserved_no_source_breakdown_use_PJ`/`..._supply_PJ`/`..._cpas` in the
  manifest. **No other quantitative result above changed** — the fix only
  makes an existing silent gap explicit; it does not add or remove any
  allocation. The Sweden package was rebuilt and all 10 tests still pass.

The large residuals are the main substantive finding. They do not break the
compatibility/accounting identities, but they show that an accepted coarse
package is a transparent calibration envelope—not a direct statistical energy
matrix.

## Review and decision record (2026-07-31)

Preserved from the changelog that used to head `eu_data_mapping.md`. These are
QA and scope decisions, not measurements.

**Independent verification passes.** Three review agents re-derived the code,
the Sweden numbers and the first five pilots (FIGARO, PEFA, IDEES, EUTL,
monetary feasibility) from source. Everything reproduced exactly except two
findings: the `CPA_B05`/`CPA_B06` silent-zero gap in the "residuals are never
hidden" claim (described in the Sweden section above, now fixed), and one
overstated roadmap line calling financial accounts "effectively done" (also
corrected). A fourth agent then re-reviewed only the `CPA_B05`/`CPA_B06` fix —
line-by-line code check, independent recomputation of 916.7847 PJ from the raw
PEFA JSON-stat, schema-leakage and merge/NaN checks — and confirmed it correct,
with one harmless latent issue (a merged audit column could go stale on
transient residual rows, never read by anything) fixed by a one-line
`uses.drop(columns="cp16_has_source_rows")`. Sweden was rebuilt and all 10
tests reran identically after each pass. **The Sweden public-core package has
been through two independent review passes with every finding addressed.**

**Three prerequisite questions, resolved without needing colleague input:**

1. *Which CPA subproducts count as energy* — unchanged. Still exactly the
   existing PEFA→CPA product map (`P23`→`CPA_C16`, `R28`/`R29`→`CPA_E37-E39`,
   `P10`/`P26`/`P27`→`CPA_D`, remaining `P14`–`P25`→`CPA_C19`). The
   residual-narrowing fix does not redefine scope; it only stops conflating
   "PEFA cannot detail this industry" with "this industry has no energy".
2. *Is a zero-quantity monetary residual still acceptable* — yes. The remaining
   118.844 bn SEK (use) and 102.567 bn SEK (supply) residuals stay as explicit,
   flagged rows, now with a clearer attribution.
3. *Is an additional EU-wide source admissible* — none was added in that pass.
   The fix reuses the already-approved `env_ac_pefasu` and
   `naio_10_cp15`/`naio_10_cp16` more carefully rather than pulling in a new
   dataset, keeping the increment tightly scoped and reviewable. PRODCOM was
   flagged as admissible for a *later* pass, which has since been executed (see
   the PRODCOM/waste pilot below).

## Official documentation (found 2026-07-29)

`data/preprocessing/data/GREU data documentation.pdf` (9 pp.) is the official
description of the Danish GREU data — read it before touching any input file.
Points that matter for the EU work:

- **§1.2.3 lists the Eurostat databases** where the aggregated versions of the
  underlying Danish data are published (SUTs/IOTs, PEFA energy accounts, air
  emissions, NA aggregates, sector accounts, GFS, and the ETS Union Registry) —
  i.e. the doc itself endorses the Eurostat replacement route this mapping
  pursues, and cites the Union Registry (EUTL) as the source `ets.xlsx` was
  built from, softening the EUTL scope caveat in the roadmap.
- Confirms the GREU-IOT is **industry-by-industry** (pilot's choice was right),
  compiled with the Fixed Product Sales Structure assumption; trade margins go
  to industries 45000/46000/47000.
- **Danish import rows are themselves modelled**: imports are distributed across
  foreign industries by assuming imported products are produced by the same
  industries as in Denmark, proportionally. So the pilot's import-composition
  discrepancy is a difference between two models (DST's proportionality vs
  FIGARO's inter-country structure), not data vs model.
- Confirms `cons_hh_foreign` = foreign tourists'/business travellers'
  consumption in DK (matches the pilot's OP_NRES identity) and the 2020 rate
  100 DKK = 13.415 EUR (≈7.4543, matches the pilot's 7.4542).
- §5: energy/emission accounts follow the SEEA **residence principle**
  (Danish operators' international transport included);
  `emission_bridge_items.xlsx` bridges to UNFCCC territorial — largely answers
  colleague question 2 (bunkers).
- §8/§9 (financial accounts, government finances) are stubs — "[FURTHER
  DESCRIPTION NEEDED]".

## Pilot results — FIGARO DK 2020 vs `io_long_format.xlsx` (2026-07-29)

Pilot (next-steps item 1) executed 2026-07-29. Artifacts: scripts
`data/preprocessing/scripts/download_figaro_dk_2020.py` + `reconcile_figaro_dk_2020.py`
(re-runnable), raw SDMX-CSV + provenance in `data/preprocessing/data/figaro_raw/`,
comparison workbook `data/preprocessing/data/figaro_dk2020_reconciliation.xlsx`.
Source: **FIGARO 2026 edition**, industry-by-industry (`naio_10_fcp_s3/u3/ii3`),
Eurostat SDMX API, 64 NACE Rev. 2 industries, MIO_EUR basic prices, converted at
7.4542 DKK/EUR (`ert_bil_eur_a` 2020 average). All figures below in bn DKK.

**Verdict: FIGARO maps on very well at the aggregate level** — it is benchmarked
on the same Danish national accounts. Exact (≤0.1%) matches: total output 4055.4,
D1 1210.4, B2A3G 824.0, D29X39 −13.1, gov. consumption 576.1, GFCF 516.1,
inventories 13.5. Household-consumption identities are exact once FIGARO's
adjustment rows are used: `cons_hh` = P3_S14+P3_S15+OP_RES+OP_NRES (1089.67 both);
`cons_hh_foreign` = −OP_NRES (27.75) — i.e. non-residents' purchases in DK, and
Danish `cons_hh` includes NPISH.

Granularity: reconciliation runs on 28 clusters (corrected 2026-07-31 — this
section originally misstated the count as 24; see the employment-pilot
correction note) (connected components of the
many-to-many GREU↔A64 map); FIGARO is coarser in 7 clusters covering 34 of 57
GREU industries (agriculture 11→A01, food 5→C10-12, waste 5→E37-39, land/water
transport 8→H49+H50, …). FIGARO industry `U` is unmapped/zero.

Main discrepancies:
1. **Re-exports** — Danish import rows send 239.8 to the export column; FIGARO's
   inter-country logic has no re-exports → FIGARO total imports 918.8 vs Danish
   1180.1 (−22%). Excluding re-exports the gap is −21.6 (−2.3%), mostly OP_RES
   treatment (17.2).
2. **Import composition** — FIGARO carries foreign trade/transport/finance
   margins as separate service rows where Danish CIF goods imports embed them:
   goods rows lower (C13-15+C26-C31_32 −140, C21 −56, C10-12 −37, H52 −74),
   services higher (G46 +52, K64-K66 +51, G47 +27).
3. **Real-estate boundary** — output L +94.3 / business-services cluster −96.2
   (mirrored in B2A3G ±45, D1 ±11–12). GREU 68203 "Housing sector" is dwellings
   only; the rest of NACE L sits in GREU 71000 — the `industries_naceA64_map`
   line L↔68203 is **not value-consistent** and needs a note or a split key.
4. **GDP +3.1 (+0.1%)** — entirely taxes on products: FIGARO D21X31 305.3 vs
   Danish tax_products+tax_vat 302.2. FIGARO hits official DK GDP (2326.6).
5. **Cell-level allocations differ even where totals are exact** (hh consumption
   by industry ±16, exports ±8): FIGARO models its own margin/tax/use allocation
   rather than using DST's.

Gotchas for future pulls:
- Eurostat API can return an HTML "Server temporarily unavailable" page **with
  HTTP 200**; the downloader validates content and retries.
- `naio_10_fcp_s3` spells NACE codes differently (`C10-C12`, `E37-E39`) from
  `ii3`/`u3` (`C10-12`, `E37-39`) — normalize before filtering or rows silently
  drop.
- `metadata.xlsx` map row 19 labels GREU 13150 "Manufacture of machines and
  electronics" but maps it to C13-C15 textiles among others — label looks wrong;
  the code mapping itself appears intentional.
- Danish 5-way tax split vs FIGARO's single D21X31 row: matches as a sum only —
  confirms the tax-split gap above.

## Pilot results — Eurostat PEFA / air accounts vs GREU energy data (2026-07-30)

Pilot (next-steps item 2) is complete. Artifacts: re-runnable downloader and
reconciliation scripts in `data/preprocessing/scripts/`, raw official JSON-stat
responses plus provenance in
`data/preprocessing/data/eurostat_energy_emissions_raw/`, and the 16-sheet
workbook
`data/preprocessing/data/eurostat_energy_emissions_dk2020_reconciliation.xlsx`.
Source URLs and filters are recorded in the workbook and raw-data README.

### Physical energy: high aggregate coverage, clear scope boundary

**Verdict: PEFA can reproduce the physical backbone closely, but not the full
GREU detail.** GREU supply/use is 2,251.550 PJ. A like-for-like PEFA boundary —
all energy products P08–P27, renewable natural inputs N03/N04/N05/N07 and
energy-bearing waste residuals R28/R29 — is 2,237.794 PJ: **−13.756 PJ
(−0.611%)**. PEFA supply and use and GREU supply and use each balance internally.

The raw PEFA all-flow total is 3,702.820 PJ and must not be compared directly:
it also counts upstream natural inputs and all energy residuals, including
1,155.402 PJ of `R30` losses/dissipative heat. On the comparable flow mapping:
domestic production is −25.508 PJ (−2.63%), imports +9.724 PJ (+0.84%), and
natural/residual other supply +2.027 PJ (+1.66%). Households (+0.098 PJ),
exports (+0.215 PJ) and inventories (+0.021 PJ) are all within 0.1%. PEFA does
not publish GREU's separate 35.543 PJ transmission-loss use cell.

Product detail is partly reproducible, but the pilot exposed four issues in the
existing `energy_products_pefa_map`:

1. `sem_refin_oil` is misspelled; the data use `semi_refin_oil`.
2. P18 heating/other gasoil (146.140 PJ) is absent from the diesel mapping.
   P17+P18 = 238.361 PJ, matching `diesel_transp`+`bunk_trucks` to rounding.
3. Environment-supplied `heat_pump` belongs with renewable natural inputs:
   PEFA N03+N04+N05+N07 = 79.562 PJ, exactly GREU
   `renewable`+`heat_pump` to rounding, rather than with P27 output heat.
4. P10 derived gas (0.555 PJ) remains unmapped.

The reconciliation applies these as explicit pilot adjustments but does **not**
change `metadata.xlsx`; owner review is needed first.

Industry comparison uses 28 many-to-many concordance clusters (corrected
2026-07-31 from a misstated 24; see the employment-pilot correction note).
PEFA is coarser
in 7 clusters covering 36 of 57 GREU industries. It cannot reproduce GREU's
industry purpose split (`process_normal`, `process_special`, `heating`,
`transport`, `in_ETS`). However, PEFA itself does publish the three broad
household end uses: total household use matches closely (253.760 vs 253.662 PJ,
+0.039%), while the allocation differs (heating −6.932 PJ, transport +0.359,
other/appliances +6.671).

### Air emissions: concept match requires both GREU emissions files

`env_ac_ainah_r2` publishes **total** emissions by activity; it cannot be
compared like-for-like with the energy-only emissions in
`energy_and_emissions.xlsx`. Adding `non_energy_emissions.xlsx` reconstructs the
comparable GREU air-account boundary:

- fossil CO2: Eurostat 67,023.396 vs GREU 67,028.003 kt (**−4.607 kt,
  −0.0069%**);
- biogenic CO2: 17,036.781 vs 17,036.703 kt (+0.078 kt);
- F-gases: 364.427 vs 364.426 kt CO2e (+0.001 kt);
- methane: 334.834 vs 308.405 kt (**+26.430 kt, +8.57%**);
- N2O: 20.672 vs 20.036 kt (**+0.636 kt, +3.17%**);
- total GHG: 82,241.335 vs 81,337.382 kt CO2e (**+903.953 kt,
  +1.111%**).

The GHG gap is almost entirely the CH4/N2O difference; the largest cluster is
agriculture (A01: +811.038 kt CO2e). **Follow-up 2026-08-19 (Pilot 11):**
this is not a missing source. The CH4 gap is A01 and two stacked
differences (GREU below current CRF3; ainah above CRF3). See Pilot 11
below; do not re-investigate as a data-availability question.

### Residence principle and bunker scope

The scope question is now resolved. Both GREU and Eurostat environmental
accounts use the **residence principle**, so Danish-resident ships/aircraft are
included wherever they operate. GREU's three explicit bunker products total
497.799 PJ and 39,138.053 kt CO2e. The GREU `internat_transp` bridge is
39,022.027 kt CO2e, 116.026 kt lower. The bridge, not an ad-hoc subtraction of
bunker rows, is the correct route to territorial/UNFCCC scope. PEFA preserves
the resident transport-industry total but merges bunker fuels into
P15/P17/P19, so the explicit bunker-product identity is lost.

**Remaining structural losses:** no monetary prices/margins/taxes/VAT, no
industry-purpose split, no energy/non-energy split in the air account, loss of
GREU industry subdivisions and explicit bunker products. These are
classification/model-construction gaps; they do not undermine the strong
aggregate physical match.

## Country-genericity evidence — PEFA and air accounts EU-wide (2026-09-08)

Measured live against the Eurostat API while building `EnergyBalanceData.jl` in
the Julia repo. Probe scripts were scratch, not checked in; every figure below
is reproducible from `env_ac_pefasu` and `env_ac_ainah_r2` with no filter on
`prod_nrg` or `nace_r2`.

### Coverage: the observed half of the account is complete EU-wide

`env_ac_pefasu` and `env_ac_ainah_r2` both publish at NACE section grain with
the same `HH_HEAT`/`HH_TRA`/`HH_OTH` household split. **All 27 member states
publish both, complete for 2015–2019** — 31 geo codes including CH, IS, NO and
`EU27_2020`. PEFA reports 35 geos in total; `AL` publishes no calibration year,
and `MK`, `RS`, `TR` are partial. Air emissions cover 33 geos, all complete.
Denmark publishes 2010–2023; the `time` dimension advertises 2000–2024, but a
whole-table request for 2000, 2005, 2009 or 2024 returns zero cells.

So **no concordance is needed on the activity dimension**, and the industry
purpose gap is a construction gap, not a coverage gap: it is published by
nobody, for either dataset.

### `SD_IO` is required for the balance, and Denmark hides that

PEFA's physical balance — supply equals use per resident activity — **only holds
if `SD_IO` is inside the sum.** Tested for 2019 on all 34 reporting countries at
`rtol = 1e-4`, `atol = 1e-3`:

| | countries failing the per-activity balance |
|---|---|
| with `SD_IO` | **0 of 34** |
| without `SD_IO` | **12 of 34** |

The twelve are BG, CY, CZ, EL, ES, FI, IE, IS, LU, NO, PT and the `EU27_2020`
aggregate. Sizes are far beyond rounding: Spain books 17.138 PJ of `SD_IO` in
section `C`, Norway 47.563 PJ in `B` and fails on 18 of its 21 sections. In every
case the discrepancy sits on the use side and equals the supply-minus-use gap to
within 0.0002 PJ.

**Denmark reports `SD_IO = 0` throughout**, so a Denmark-only check shows a clean
0.0003 PJ worst gap and gives no hint that eleven other countries need the term.
`SD_IO` is not a group total and double counts nothing — it is what makes the
account close. It belongs inside the balance sum and outside the product set the
model consumes.

### Household purpose is real information — except in Denmark

PEFA's household purpose split was checked for 2019 across twelve countries by
counting products used under more than one purpose:

| | |
|---|---|
| countries where at least one household product spans >1 purpose | **11 of 12** |
| Denmark | **0 products span >1 purpose** |

In Denmark each product maps to exactly one purpose (only `P14` in 2015 is
split), so the purpose share is 1.0 in 1,432 of 1,433 cells and carries no
information beyond a product-to-purpose lookup. Every other country tested
splits several products, and **every country except Denmark books household
electricity `P26` across purposes** — DE, FR, SE, NL, ES, IT, FI and EL across
all three; PL, AT and NO across heating and other.

This matters for the climate model: electric heating is visible in the account
everywhere except Denmark, so an EU-wide purpose satellite is worth
substantially more than the Danish file suggests.

### `GHG` decomposes exactly, and `CO2_BIO` sits outside it

`env_ac_ainah_r2`, Denmark 2019, `TOTAL_HH`, kilotonnes:

```
CO2          78,399.80011
CH4_CO2E      9,362.65249
N2O_CO2E      5,478.44467
HFC_CO2E        319.54537
PFC_CO2E          0.99412
NF3_SF6_CO2E     73.41446
             ------------
sum          93,634.85122
GHG reported 93,634.85121     gap 1e-5 kt
```

`CO2_BIO` is 16,707.63007 kt and is **not** part of `GHG`; `CO2` in this dataset
is fossil only. Netting biogenic against fossil CO2 is the easiest way to break a
combustion/process split. Implied global warming potentials are exactly AR5:
`CH4_CO2E/CH4` = 28.0000 and `N2O_CO2E/N2O` = 265.0000, so they can be asserted
against a documented constant rather than hard-coded.

Two further activity-side identities hold exactly for Denmark 2019 CO2 and are
usable as build-time invariants: `TOTAL_HH` = `TOTAL` + `HH`
(78,399.80011 = 70,288.59884 + 8,111.20127), and `HH` = `HH_HEAT` + `HH_TRA` +
`HH_OTH`. Note `TOTAL` excludes households in both datasets.

### Country-genericity: the module runs unchanged, and the assertions are calibrated right

The Julia module was run for one country at a time in a fresh process, swapping
only `Settings.country_code`. Nine of eleven produced a CSV with no code change:
DE 4,807 rows, FR 6,015, ES 5,489, NO 4,356, PL 5,474, EL 4,418, CY 3,353,
LU 3,256, MT 2,730. Each covers all five calibration years, so those nine are
confirmed over 120 account-years each. `TR` failed correctly, naming the two
years it does not publish.

**Coverage assertions, all 35 reporting geos.** 31 pass. The four failures —
`AL`, `MK`, `RS`, `TR` — are *year* coverage only, all non-EU candidates. **No
geo is missing any of the 31 products, or any of the 24 resident accounts and 3
boundary accounts.** The fail-fast decision on products therefore costs nothing:
no real country is rejected for lacking a product code.

**Balance assertion, the 27 member states × 24 accounts × 5 years = 3,240
checks.** 25 member states pass every one. Two fail, both from defects in the
source rather than the method, and both confined to 2015–2016:

| geo | failing | cause |
|---|---|---|
| CZ | 2015 `A C D E`, 2016 `A C D E` | the supply side of section `A` is not reported. `P23` biomass shows 0.00 PJ in 2015–2016 against 110.20–122.29 PJ in 2017–2019, and `P25` biogas 0.00 against ~21. Use is unchanged across all five years, so roughly 130 PJ of output is simply absent. |
| SE | 2015 `B C D` | 2015 is internally inconsistent; `C` is out by 51.5 PJ. 2016–2019 close to exactly 0.00. No single missing block — a bad vintage rather than a reporting gap. |

**Every one of the 27 member states balances on 2017–2019.** So the constraint
is `Settings.first_data_year = 2015`, not the energy module: a run that starts in
2017 builds all 27, and one that starts in 2015 builds 25 and stops with a named
account and year for the other two. That is the assertion working, not failing.

**`EU27_2020` fails, and does not matter.** The aggregate is out by 3,201 PJ in
section `A` in 2015 and 2016 — 65% relative — and by 2,192 PJ in `C`. It is not
a model target; recorded only so nobody spends a morning on it. Every member
state that composes it is clean in those sections.

**No Danish constant survives in the code.** `EnergyBalanceSettings.jl` and
`EnergyBalanceData.jl` between them hold four numeric literals: the TJ→PJ factor,
two balance tolerances and a share-sum tolerance. There is no hard-coded `"DK"`.
Country and years come from `Settings.jl`.

**Where Denmark did leak in, it leaked into the *sets*, not the code.** Both
defects found on 2026-09-04 — `SD_IO` excluded, and the purpose split judged
worthless — were decisions taken on Danish evidence and written into
`EnergyBalanceSettings.jl`. Neither is visible by reading the code. The
generalisable lesson is that set membership and tolerances are the Denmark-risk
surface, and that a single-year cross-country probe is not the same test as the
calibration window: the 2019-only sweep passed `CZ` and `SE`, which fail in 2015.

### Negative cells are physical

`CH_INV_PA` books a stock drawdown as negative use — Denmark 2017 shows −17.167
PJ of `P19` and 2019 −16.051 PJ of `P23`. A positivity assertion copied from
`IntermediatesData.jl` would stop the build on valid data. Energy carries sign
where the monetary input-output table does not.

### The model-level balance is a different invariant from the data-level one (2026-09-11)

Swept live across all 27 member states. **The data step asserts the balance with
`SD_IO` inside the sum, then drops `SD_IO` when it writes the CSV. The model
module asserts the same balance on those cells, so it asserts it without
`SD_IO`.** Those are two different statements, and the second is exactly the
configuration already measured to fail in 12 of 34 countries on 2026-09-04.

Nine countries fail the model's test constraint at t1 = 2019, tolerance
`max(1e-3, 1e-4 · throughput)`:

| geo | account | supply PJ | use PJ | gap PJ | gap % |
|---|---|---|---|---|---|
| ES | iC | 5820.23 | 5803.09 | +17.14 | 0.295 |
| FI | iC | 1545.31 | 1545.99 | −0.68 | 0.044 |
| EL | iC | 1552.16 | 1552.61 | −0.45 | 0.029 |
| LU | iD | 16.49 | 16.79 | −0.30 | 1.807 |
| PT | iC | 927.87 | 927.73 | +0.14 | 0.016 |
| BG | iC | 518.10 | 518.16 | −0.058 | 0.011 |
| CZ | iH | 129.37 | 129.31 | +0.052 | 0.040 |
| IE | iC | 254.72 | 254.70 | +0.027 | 0.010 |
| CY | iC | 11.50 | 11.50 | −0.0014 | 0.012 |

Over 2015–2019, 15 countries fail at least one account-year this way; only the
2019 column bites, because the model's equations run `t1:T`. `SD_IO` is almost
always booked against section `C`, twice elsewhere (`LU`/`iD`, `CZ`/`iH`).

**Mechanism confirmed numerically:** for every model-level gap in every country
outside the known CZ/SE source defects, `gap_without_SD_IO + SD_IO_net = 0` to
within 3e-4 PJ. The discrepancy is the entire explanation. Denmark hides it
exactly, because Denmark books `SD_IO = 0`.

This is the **third** time the same lesson has bitten, and the third time it sat
in a set-level decision rather than in the logic: first `SD_IO` excluded from the
product list, then the household purpose split judged worthless on Danish
evidence, now `SD_IO` dropped at the CSV boundary.

### After the fix: all 13 in-scope countries pass (2026-09-14)

Scope is now 13 countries (Martin, 2026-09-11; see `eu_data_mapping.md`). With
`SD_IO` carried into the model as `qEDiscrepancy_d` on the supply side, and the
data-step balance asserted from `calibration_year - 2` = 2017, the logic was
re-run against the same raw pulls:

| check | result |
|---|---|
| data-step balance, 2017–2019 | **13 of 13** |
| model test at t1 = 2019, `SD_IO` included | **13 of 13**, worst gap 0.0003 PJ in any account |
| ES `iC`, the sharpest case | 0.0002 PJ, down from 17.14 without the fix |
| data-step balance, 2015–2016 (loaded, not asserted) | SE fails 2015 in `B` (+4.18), `C` (+51.51), `D` — the known unpublished rows |

The worst gap across all 13 after the fix is the same order as Denmark's has
always been, which is the rounding floor of the source.

**Confirmed on the real code the same day.** `EnergyBalanceData.jl` was run once
per country in a fresh process, and every one of the 13 wrote its CSV — SE
included, because the balance is now asserted from 2017. Reading the model's
balance off each real CSV gives 13 of 13 at t1 and on 2017–2018, worst gap
0.0003 PJ. This was the first run of `discrepancy_by_account` on non-zero
`SD_IO`, and the sign is right: ES `iC` 2019 carries `qEDiscrepancy_d = −17.14`,
exactly closing supply 5820.23 against use 5803.09. Countries with non-zero
discrepancy cells: ES 8, FI 5, FR 5, PT 5, IT 3; the other eight are zero
throughout. CSV sizes run from 4,235 rows (PT) to 6,125 (FR).

### The mask fill invents nothing (2026-09-11)

The model's index mask is over `(product, account)` pairs while the data is
`(product, account, year)`, so a pair reported in any year gets a variable in
every year and the module fills `0.0` where the source has no row. Checked cell
by cell for all 27 member states: **every filled cell is a reported zero in the
source, not an unpublished one** — except CZ (16 cells) and SE (9 cells), which
are the known 2015–2016 source defects. The largest value behind any
unpublished-in-2019 cell is 0.0 PJ. Use pairs absent in 2019 range from 2 (CY,
EL, SI) to 53 (BG); supply pairs from 0 (EL, FI, FR, LU, MT, SE, SI, SK) to 19
(EE).

Mask sizes span supply 42 (MT) to 133 (IT), use 200 (LU) to 373 (PL). No
resident account in any country has zero supply pairs or zero use pairs.
Sections `T` and `U` do not enter the mask at all — `iU` absent in 15 countries,
`iT` in 14 — and stay inside the permitted set, so no assertion fires.

### Supply equals use per product across the whole economy (2026-09-11)

Denmark 2015–2019: **130 of 131 product-years close to under 0.001 PJ**, worst
`P21` 2015 at 0.0086 PJ. `P26` electricity 2019 is 150.001 against 150.001.

This is the market-clearing identity the GAMS model writes as `qEtot[e,t]`
(`energy_markets.gms:230`). The earlier note that "the invariant does not hold
per product" is true **within an activity** and false **across all accounts** —
transformation and trade cancel once every account is summed.

**Verified for the 13 on 2026-09-15 — and it needs a discrepancy term, exactly
like the per-account balance.** PEFA carries `SD_SU` as a code on the activity
dimension, labelled *"Statistical discrepancy between supply and use of energy
for total activities"*. It is not a total. It is the per-product counterpart of
`SD_IO`: `SD_IO` closes each account summed over products, `SD_SU` closes each
product summed over accounts. Per product, 2017–2019, all accounts including the
three boundary accounts, tolerance `max(1e-3, 1e-4 · side)`:

| geo | product-years off without `SD_SU` | with `SD_SU` | worst without |
|---|---|---|---|
| AT, BE, DK, IT | 0 | 0 | — |
| DE | 36 | 0 | 2019 `P13` +65.66 PJ |
| EE | 14 | 0 | 2019 `P26` +1.69 |
| ES | 44 | 0 | 2019 `R30` −21.46 |
| FI | 59 | 0 | 2018 `P17` +18.34 |
| FR | 51 | 0 | 2017 `P18` −160.87 |
| LV | 6 | 0 | 2019 `P17` −1.71 |
| NL | 12 | 0 | 2018 `P13` +5.71 |
| PT | 52 | 0 | 2019 `R30` −3.88 |
| SE | 67 | 0 | 2018 `P19` −38.79 |

With `SD_SU` every product in every one of the 13 closes. Denmark books it as
zero, so the Danish check on 2026-09-11 could not show the dependency — the
fourth time the same lesson has bitten. `SD_SU` sits in the Julia module's
`source_activity_aggregate` and is described there as a total that re-counts;
that is wrong, though harmless until something uses the economy-wide product
balance.

### What the module puts on disk (read back 2026-09-10)

`model_julia/data/energy_balance/energy_balance.csv`, Denmark 2015–2019, 4,714
rows: `qESupply_e_d` 416, `qEUse_e_d` 1,432, `qEUse_e_m_d` 1,433,
`uEPurpose_e_m_d` 1,433. Byte-identical across runs.

Control sums for 2019, in PJ, read back from the file rather than from the
fetch:

| account | supply | use | |
|---|---|---|---|
| resident, all 19 | 2,407.04 | 2,407.04 | balance holds account by account |
| `iH` | 659.16 | 659.16 | 484 PJ of it is international bunkers |
| `iC` | 456.00 | 456.00 | |
| `iD` | 412.22 | 412.22 | |
| `iB` | 356.91 | 356.91 | |
| households | 271.84 | 271.84 | the only account with a purpose split |
| `environment` | 498.27 | 1,295.80 | natural inputs in, R30 losses out |
| `rest_of_world` | 1,248.82 | 501.79 | supply is import, use is export |
| `inventories` | 44.85 | −5.65 | negative use is a stock drawdown |

The three boundary accounts are asymmetric by construction. If they balanced,
something would be wrong.

**Only 19 of the 21 NACE sections appear.** Sections `T` (households as
employers) and `U` (extraterritorial bodies) report zero energy, and the module
drops exact zeros. This is why `activity_balance_atol` exists: a purely relative
tolerance would divide by zero on those two.

Largest products by use in 2019: `R30` losses 1,295.80, `P19` residual fuel oil
644.91, `P12` crude oil 423.32, `N01` fossil natural inputs 334.24, `P13`
natural gas 298.82, `P18` heating gasoil 157.26, `P26` electricity 150.00, `P23`
solid biomass 122.17. `R30` being the single largest flow in the account is
expected — it is where every conversion loss in the economy lands.

## Country register — everything measured, per country (consolidated 2026-09-24)

**Why this section exists.** From 2026-09-22 the deliverable is Denmark alone, so
no other country's defect is fixed. But everything measured about the others is
kept here, because it may be asked for later — Martin has said he may want a
country-by-country overview. **Add to this section whenever a country fact is
measured, even when it changes nothing for Denmark.** Nothing here is derived;
every line was measured live against the Eurostat API on the date given.

**Two separate questions per country.** *Can the macro model be built at all?*
depends on the four input-output tables (`naio_10_cp15`, `cp1610`, `cp1620`,
`cp1630`), which `IndustryResolutionData.jl` requires for **every** year in
`first_data_year:calibration_year`. *Can the energy account be built?* depends on
`env_ac_pefasu`, which is far better covered. The input-output side is the
binding one everywhere.

### Input-output table coverage by year (measured 2026-09-22)

A year counts when all four tables publish at least 40 codes on **both** the
industry and the product axis.

```
           12  13  14  15  16  17  18  19  20  21  22  23
DK          x   x   x   x   x   x   x   x   x   x   x   .
AT          x   x   x   x   x   x   x   x   x   x   x   .
BE          x   x   x   x   x   .   .   x   x   x   x   .
FI          x   x   x   x   x   x   x   x   x   x   x   x
FR          x   x   x   x   x   x   x   x   x   x   x   .
IT          x   x   x   x   x   x   x   x   x   x   x   .
PT          x   x   x   x   x   x   x   x   x   x   x   x
NL          .   .   .   .   .   .   .   .   .   x   x   x
EE          .   .   .   .   .   .   .   .   x   x   .   .
SE          .   .   .   x   .   .   .   .   .   x   x   x
LV          .   .   .   x   .   .   .   .   x   .   .   .
DE          .   .   .   .   .   .   .   .   .   .   .   .
ES          .   .   .   .   .   .   .   .   .   .   .   .
```

Method notes worth keeping, because both cost a wrong answer once: the product
total is **`CPA_TOTAL`**, not `TOTAL`, and pinning `TOTAL` on the product axis
returns an empty frame that looks exactly like missing data; and an unfiltered or
multi-year request returns **HTTP 413**, which a bare `try/except` turns into
"no data".

### Per country

**DK — the deliverable. Everything works.**
Input-output 2012–2022 (2023 not yet published). PEFA 2010–2023, although the
`time` dimension advertises 2000–2024. Industry resolution: **64 groups, exactly
A64**, with a single multi-member group `iL` = `L68A;L68B`. **PEFA publishes all
64 groups directly** — no member summing needed anywhere, including `L`. The
balance closes account by account at A64 for 2017, 2018 and 2019; the largest
deviation is 0.3 TJ (`iC26`, `iC30`, `iM73`, `iK66`, `iN79`, `iS94`, `iS96`),
which is Eurostat's rounding to 0.1 TJ, not an imbalance. **`SD_IO` is published
for all 88 accounts and every single one is exactly zero**, so Denmark's account
closes on its own and the discrepancy does no work. Two quirks: hard coal is
reported under `P09` with `P08` at zero, and 484 PJ of section `H` use is
international bunkers, 23 % of resident throughput.

**DK, air emissions (measured 2026-09-25).** `env_ac_ainah_r2` publishes all 64
of Denmark's industry groups, in the same spellings as PEFA, for 2017 and 2019.
The groups sum exactly to their sections (`C` 5,683.9 kt `GHG` in 2019) and to
`TOTAL` (85,261.7 kt in 2019; 87,948.5 kt in 2017). Households are split into
`HH_HEAT`, `HH_TRA` and `HH_OTH`, as in PEFA. Dimensions `freq, airpol, nace_r2,
unit, geo, time`; 24 `airpol` codes.

**DK, emission-relevant energy use (measured 2026-09-25).** `env_ac_pefasu`
publishes `stk_flow = ER_USE` ("Emission-relevant use") beside `USE`. Denmark
2019, energy products `P08`–`P27`, in PJ:

| | `USE` | `ER_USE` |
|---|---|---|
| `TOTAL` | 1,586.4 | 987.8 |
| `HH` | 271.8 | 158.3 |
| `C19` | 350.3 | 16.9 |
| `D` | 304.4 | 159.3 |
| `H` | 659.2 | 654.1 |
| `H50` | 577.1 | 576.9 |

The largest gaps are crude oil `P12` in `C19`, 330.7 PJ, which is refinery input
and is not burned, and natural gas `P13` in `D`, 140.4 PJ. The household gap is
`P26` and `P27` alone. At `TOTAL`, `ER_USE` carries `P08`–`P25`, the natural input
`N01`, and the waste residuals `R28` and `R29`. It carries no `P26`, `P27`, `R30`
or `R31`. Bunkers are inside `ER_USE`, because `H50` is almost unchanged. So an
emission factor applied to `USE` would count the crude oil refined in `C19` as
burned there. `ER_USE` is the flow the factors belong on.

**DK, both emission sources across the data window 2015–2019 (measured
2026-09-28).**

- **`ER_USE` coverage.** Every year has 2,117 rows. All 64 model groups and all
  three household codes are published. The same 21 products appear each year:
  `N01`, `P08`–`P25`, `R28` and `R29`.
- **Totals.** `TOTAL` + `HH`, the sum over those 21 products, runs 1,076.8,
  1,178.1, 1,195.7, 1,204.0 and 1,162.4 PJ.
- **`ER_USE` never exceeds `USE`**, cell by cell, in any account, at a 0.1 TJ
  tolerance. There are six exceptions, all in the all-flow total `NRG_FLOW`:
  `P09` in 2015 and 2016, `P11` in 2015, `P23` in 2016 and 2017, and `P24` in
  2016.
- **No `ER_USE` cell lacks a `USE` cell.** No boundary account (`ENV`, `ROW_ACT`,
  `CH_INV_PA`) carries non-zero `ER_USE`.
- **`env_ac_ainah_r2` in `THS_T` is complete.** It publishes all ten gases the
  plan takes, for all 64 groups and all three household codes, in every year:
  `GHG`, `CO2`, the four other CO2e components, `CH4`, `N2O` and `CO2_BIO`.
  `GHG` equals the sum of its six components at `TOTAL_HH`, and the 64 groups sum
  exactly to `TOTAL`, in every year. The `GHG` `TOTAL_HH` series is 91,981.2,
  97,429.1, 96,488.6, 97,198.6 and 93,634.9 kt.

**DK, PJ against money at A64 (measured 2026-10-26).** Natural gas users buy
from `D`, not `B`: 30 industries use gas with no `B` purchase. 251 cells with
12.2 PJ lose their money cell to forecast pruning. Numbers in "PJ against money
at A64 — Julia step 9a" below.

**DK, the coal under `P09` is other bituminous coal (measured 2026-09-28).**

- **PEFA.** Hard coal `P08` is zero in every year 2015–2019. All of `P09` is
  emission-relevant use (`ER_USE` = `USE` in every cell), in PJ: 76.0, 87.8,
  65.4, 67.2 and 37.8. Energy supply `D` takes 89–94 % of it, from 71.5 to 33.5
  PJ. The rest is `C23`, 2.0–3.5; `C10-12`, about 1.2; `A01`, falling from 0.7 to
  0.2; `C20`, zero from 2018; and `B`, about 0.1.
- **The energy balance.** `nrg_bal_c`, gross inland consumption, puts Denmark's
  solid fossil fuels **entirely under `C0129` other bituminous coal**: 75.6,
  83.6, 64.0, 66.3 and 40.3 PJ. Lignite `C0220`, sub-bituminous `C0210`, peat
  `P1100` and oil shale `S2000` are zero in every year. The only other solid is
  coke oven coke `C0311`, 0.3–0.5 PJ.
- **Conclusion.** Denmark's `P09` content is hard coal under a brown-coal
  label. The two series track within 1.4 PJ in 2015–2018. In 2019 the difference is
  2.5 PJ, but gross inland consumption and use are different flows.
- **What the choice of factor costs.** The IPCC 2006 defaults are 94.6 kt CO2/PJ
  for other bituminous coal and 101.0 for lignite. Using the lignite factor on
  this `P09` would overstate Danish coal CO2 by 6.4 kt/PJ: about 0.24 Mt in 2019
  and 0.56 Mt in 2016, almost all of it in `D`.

**DK, the process rest with IPCC factors (measured 2026-09-28).** This is air
emissions minus IPCC 2006 default factor × `ER_USE`, per account, over 64
groups and three household codes.

- **The factors.** Fossil factors in kg/TJ: `N01` 56,100; `P08`/`P09` 94,600;
  `P11` 107,000; `P12` 73,300; `P13` 56,100; `P14` 69,300; `P15` 71,500; `P16`
  73,300; `P17`/`P18` 74,100; `P19` 77,400. Four rows are provisional: `P10`
  44,400 (gas works gas), `P20` 57,600 (refinery gas), `P21` 73,300 and `R29`
  91,700 (municipal waste, non-biomass). Biogenic factors: `P23` 112,000, `P24`
  70,800, `P25` 54,600, `R28` 100,000. Every burned product has a factor.
- **The IPCC factors fit the pure-burning accounts** in 2016–2019. The fossil
  rest is a small positive share of reported CO2: `D` 1.9–3.3 %, `H49` 0.8–0.9 %,
  `H50` 1.1–1.2 %, `H51` 1.1 %, `HH_HEAT` 3.0–4.2 %, `HH_TRA` 1.8–1.9 %. So the
  defaults are, if anything, 1–4 % below the factors Denmark implies.
- **The whole economy.** The fossil rest is 4,561.8–4,665.5 kt in 2016–2019, and
  7,243.9 kt in 2015. The largest positive rests are `C23` (cement), about
  1.5–1.6 Mt, and `E37-39` (waste), about 1.34–1.40 Mt. The second is larger
  than expected for non-burning, and it has not been explained.
- **Small negative fossil rests occur in every year.** In 2016–2019 there are 5–7
  accounts, with a total of −41.2 to −95.5 kt, at most 0.12 % of national fossil
  CO2. The largest are:
  - `C19`: −2.1 to −53.4 kt, 0.2–5.9 % of its fuel CO2, with provisional rows
    for refinery fuels.
  - `A03`: −15.6 to −30.3 kt, 4–8 %.
  - `HH_OTH`: −19.1 to −23.5 kt, 21–24 %; positive (+18.6) in 2019.
  - `C16`, `A02`, `H53`, `C33`: below 4 kt each.
- **2015 is an outlier.** `H49` has −1,324.7 kt, which is 41 % of its fuel CO2,
  while `H50` is +5,591.6 kt. It looks as if transport fuel is booked in different
  accounts in `ER_USE` and in the air account that year. The model does not read
  2015.
- **The biogenic rest does not fit.** It is negative in 17–27 accounts per year,
  with a total of −1.4 to −2.8 Mt: `D` −9 to −12 % of its biogenic fuel CO2,
  `HH_HEAT` −10 to −21 %, and `C16` −60 to −84 % (for example 556.7 kt from fuel
  against 220.5 kt reported in 2019). This is too large for factor precision. It
  is either a difference in definition or wood in `ER_USE` that is not burned.

**DK, why the biogenic rest does not fit (measured 2026-09-30).** The implied
factor is reported `CO2_BIO` ÷ biogenic `ER_USE` (`P23`, `P24`, `P25`, `R28`),
compared with the IPCC mix for the same fuels.

- **Whole economy: IPCC fits.** The implied factor is 99.0, 105.0, 101.0, 97.0
  and 99.7 kt/PJ in 2015–2019. The IPCC mix is 104.3, 103.4, 103.1, 101.9 and
  99.7. The national match is partly offsetting errors, as the next two points
  show.
- **Wood: Denmark implies less CO2 per PJ than IPCC's 112.**
  - Household heating burns almost only `P23`. Its implied factor is 86.3–100.6
    against an IPCC mix of 108–112, and it varies from year to year.
  - Energy supply `D`, mostly `P23`, implies 88.4–94.4 from 2016, against 100.8–104.0.
  - So either the two sources disagree on household and plant wood, or the
    factor behind the air account is 10–20 % below IPCC's.
- **Waste: booked in different industries in the two tables from 2016.**
  - In 2015, renewable waste `R28` had 15.86 PJ of `ER_USE` in `E37-39`.
  - From 2016, its `R28` `ER_USE` is 0.00, while its `R28` `USE` is 18.4–19.7 PJ.
  - The air account still books 2,010–2,152 kt of `CO2_BIO` in `E37-39` in
    2016–2019. There is only 0.36–0.52 PJ of biogenic fuel there, so the
    implied factor is 3,900–5,500 kt/PJ.
  - Meanwhile wood products `C16` carry 4.9–8.9 PJ of `R28` `ER_USE`, and
    report only 146–222 kt, an implied 16–40 kt/PJ. `D` carries 5.4–6.4 PJ of
    `R28` from 2016.
  - The same mismatch probably explains the unexplained fossil rest of about
    1.35–1.40 Mt in `E37-39`: the CO2 of plastic waste `R29` burned there is
    booked in `E37-39` without matching `ER_USE`. Not yet measured for `R29`.
- **No account reports `CO2_BIO` without any biogenic `ER_USE`.**

**DK, where the burned waste went, and what else Eurostat has (measured
2026-09-30).**

- **The flows.** `env_ac_pefasu` has five `stk_flow` codes: `SUP`, `USE`,
  `USE_TRS` (transformation use), `USE_END` (end use) and `ER_USE`.
- **The waste industry burns the waste as transformation use.** Waste
  management `E37-39` uses renewable waste `R28` as `USE_TRS`: 15.86, 18.68,
  18.60, 18.41 and 19.69 PJ in 2015–2019. It uses non-renewable waste `R29` the
  same way: 13.08, 14.17, 14.35, 13.97 and 14.47 PJ.
- **Only 2015 counts it as emission-relevant.** In 2015 all of it is also
  `ER_USE`. From 2016 its `ER_USE` is 0.00 for both products.
- **The air account keeps the CO2 in the waste industry.**
  `env_ac_ainah_r2` keeps booking the CO2 in `E37-39`: `CO2_BIO` of 2,010–2,152
  kt, and a fossil rest of 1,341–1,395 kt. That matches the transformation use
  times IPCC: `R28` 19.69 PJ × 100 = 1,969 kt, and `R29` 14.47 PJ × 91.7 = 1,327
  kt in 2019. So the unexplained fossil "process" rest in `E37-39` is plastic
  waste burned in incineration plants.
- **All waste that is used is accounted for.** Resident `USE` of `R28` equals its
  supply: 2016 use 31.97 PJ against supply 32.07 PJ (`CH_INV_PA` 29.19 +
  `ROW_ACT` 2.88). Besides `E37-39`, the users are `D` (6.3 PJ `ER_USE` from 2016;
  2015 `USE` 10.18 with `ER_USE` 0), `C16` 4.9–8.9, `C23` about 0.8, and small
  amounts elsewhere. `R29` outside `E37-39` is only `C23`, about 0.65 PJ.
- **With all waste use counted as burned, the national biogenic total no longer
  matches.** Counting `USE` for `R28`/`R29` and `ER_USE` for everything else, it
  rises about 11–12 % above `env_ac_ainah_r2` (2019: about 18,670 against 16,708
  kt). The match at 99.7 against 99.7 kt/PJ was two errors cancelling: waste left
  out of `ER_USE`, and wood at a higher factor than the air account implies. In
  `D`, the wood implied after biogas and waste is 95.7 kt/PJ if `D`'s `R28` is
  burned there, and 103.7 if it is not, against IPCC's 112.
- **Other Eurostat emission tables.** The only independent source besides
  `env_ac_ainah_r2` is the inventory table `env_air_gge`. It is territorial and
  by IPCC source category. It has biogenic CO2 only as one national memo item,
  `CRF1D3`: 16,725.5 kt in 2019, against `env_ac_ainah_r2`'s 16,707.6. It books
  waste incineration CO2 as zero (`CRF5C` = 0), so incineration counts as fuel
  combustion under energy. The other tables are derived: `env_ac_aigg_q`
  (quarterly), `env_ac_aibrid_r2` (bridge), `env_ac_aeint_r2` (intensities),
  `env_ac_ghgfp` and `env_ac_io10` (footprints), and indicators (`cei_gsr011`,
  `sdg_13_10`, `tai08`). None gives CO2 by fuel or biogenic CO2 by industry.

**DK, CH4 and N2O from burning (measured 2026-09-30).** Figures are
`env_ac_ainah_r2`, kt CO2e, for 2017 / 2018 / 2019.

- **CH4.** The total is 9,517 / 9,587 / 9,363. The accounts that are almost
  pure burning carry 533 / 561 / 594, which is 5.6–6.3 % of the total: `D` 351 /
  392 / 437 (rising), `HH_HEAT` 129 / 115 / 104, and `H50` about 22. The rest is
  `A01` (7,990 in 2019) and `E37-39` (636).
- **N2O.** The total is 5,597 / 5,386 / 5,478. The burning accounts carry 523 /
  534 / 519, which is 9.3–9.9 %: `H50` 282–299, `D` 65–79, `HH_HEAT` 46–52,
  `HH_TRA` about 40, and `H51` about 37. The rest is mostly `A01` (4,665).
- **F-gases.** They total 492 / 551 / 394 and are not from burning.
- **Burning's share of GHG.** CH4 and N2O from burning together make about 1.1
  Mt CO2e, about 1.2 % of GHG (93,635 in 2019).
- **IPCC Tier 1 does not fit CH4.** Household wood at the residential defaults
  (CH4 300, N2O 4 kg/TJ) gives CH4 297–370 kt CO2e against 104–129 reported,
  about 3 times too high. N2O gives 37–47 against 46–52 reported.
- **The DST file carries CH4 and N2O per fuel.** `energy_and_emissions.xlsx`
  has `ch4` and `n2o` per energy row, and the GAMS model uses them per fuel
  (`qEmmE_BU`). Non-energy emissions come separately from
  `non_energy_emissions.xlsx` (`qEmmxE`).

**DK, what the four mixed PEFA products contain (measured 2026-10-01).** Four
products have more than one IPCC 2006 factor. "Burned" means `ER_USE`, and all
`USE` for waste. Figures are PJ, 2017 / 2018 / 2019.

- **`R29` non-renewable waste: municipal waste.** 17.86 / 17.30 / 17.82 PJ is
  burned: `E37-39` 14.35 / 13.97 / 14.47, `D` about 2.7, `C23` about 0.66.
  - With the municipal non-biomass factor (91.7 kt/PJ) the `E37-39` fossil rest
    is +25 / +72 / +67 kt.
  - With industrial waste (143) it is −711 kt in 2017. That is beyond the 0.5 %
    limit of about 404 kt.
- **`P20` refinery gas, ethane and LPG: mostly refinery gas.** 18.46 / 18.32 /
  19.31 PJ is burned, 78 % of it in `C19` (14.10–15.09 PJ). Then come `D` about 1.5,
  `HH_OTH` 0.75–0.88, and many small LPG users.
  - With refinery gas (57.6) the lowest `C19` rest is −53.4 kt (2018).
  - With LPG (63.1) it is −130.9, and with ethane (61.6) −109.8.
- **`P21` other petroleum products: petroleum coke in cement.**
  - `C23` burns 7.906 / 6.886 / 7.715 PJ of `P21`. `nrg_bal_c` books exactly the
    same amounts as petroleum coke (`O4694`) in non-metallic minerals final
    energy use (`FC_IND_NMM_E`).
  - The only other user is `HH_OTH`, with 0.63 PJ in 2017–2018 and 0 in 2019.
  - At petroleum coke's 97.5 kt/PJ, cement's fuel CO2 rises by about 187 kt
    (2019). Its process rest stays about 1.35 Mt.
- **`P10` derived gases: not gas works gas.** 0.59 / 0.61 / 0.59 PJ is burned:
  `HH_HEAT` about 0.35, `C20` about 0.15, and small amounts in `C21`, `O`, `I`
  and `C10-12`.
  - `nrg_bal_c` books zero manufactured gases (`C0350-0370`) in every year. Its
    only `C03` product is coke oven coke.
  - So `P10` is most likely town gas made from natural gas.
  - The factor choice moves at most 7 kt (44.4 against 56.1). Blast furnace gas
    (260) would give `HH_HEAT` a negative rest.

**DK, the bridge from the air account to the inventory (measured 2026-10-19).**
`env_ac_aibrid_r2` has the dimensions `freq, airpol, indic_env, unit, geo, time`:
24 gases, 17 `indic_env` codes, four units. The bridge is

```
AEMIS_RES (resident units, = env_ac_ainah_r2 TOTAL_HH)
  − AEMIS_RES_ABR (residents' fuel bought abroad: _WTR water, _ATR air, _LTR land, _FWTR fishing)
  + AEMIS_TER_NRES (non-residents' fuel bought on the territory: _LTR, _WTR, _ATR)
  + ADJ_SD (other adjustments and statistical differences)
  = AEMIS_TER (inventory, territory principle, without LULUCF)
```

It closes exactly for Denmark 2019 GHG: 93,634.85 − 48,321.50 + 792.36 + 0 =
46,105.71 kt. So the reconciliation item is −47,529.1 kt GHG in 2019: water
transport abroad −44,939.0, air −3,188.9, land −193.6, and non-residents' land
transport on the territory +792.4. `ADJ_SD` is 0. `CO2_BIO` has no bridge
(`AEMIS_TER` = `AEMIS_RES`). LULUCF is reported beside it (`LULUCF` 1,342.0 kt
GHG: `FORL` −2,666.4, `CRL_GRL` 3,759.7, `LULUCF_OTH` 248.7), and `AEMIS_TER_LULUCF`
is 47,207.9. The −47.5 Mt in 2019 is larger than the "about 39 Mt" in the
Danish 2020 data that was quoted to Martin on 2026-09-28.

**The bridge's end point is not the inventory total without LULUCF** (measured
2026-10-19, 2015–2019). The bridge closes exactly in every year and gas. But
`AEMIS_TER` lies above `env_air_gge` `TOTX4_MEMO` (the inventory without LULUCF
and memo items) in every year. For GHG the gap is 312.8 / 280.0 / 269.8 / 231.8
/ 239.9 kt, about 0.5–0.6 %. It is made of:

| Gas | Gap, kt |
|---|---|
| CH4 CO2e | +451.7 to +459.1 |
| N2O CO2e | −175.3 to −245.8 |
| CO2 | +22.3 to +55.7 |

`AEMIS_TER_LULUCF` does equal `env_air_gge` `TOTXMEMO` exactly, so
`AEMIS_TER + LULUCF` misses `AEMIS_TER_LULUCF` by the same gap. 2019 GHG: the
inventory is 45,865.8 kt without LULUCF and 47,207.9 kt with it. The difference
is LULUCF, 1,342.0 kt. The tables do not explain the gap; it looks like a
different allocation of CH4 and N2O between the air account and the inventory.

**Each mode abroad against the industry it comes from (measured 2026-10-22).**
Residents' emissions abroad per mode (`env_ac_aibrid_r2`), as a share of the
matching industry's emissions in `env_ac_ainah_r2`, 2019:

| Mode | GHG abroad, kt | Industry, GHG kt | Share GHG | CO2 | CH4 | N2O |
|---|---|---|---|---|---|---|
| water `_WTR` | 44,939.0 | `H50` 45,459.4 | 98.9 % | 98.9 % | 96.5 % | 99.2 % |
| air `_ATR` | 3,188.9 | `H51` 3,348.6 | 95.2 % | 95.2 % | about 100 % | 95.1 % |
| land `_LTR` | 193.6 | `H49` 1,871.3 | 10.3 % | 10.4 % | | |
| fishing `_FWTR` | 0.0 | `A03` 341.1 | 0 | | | |

Every share is at most one. Water abroad is 42,201.0 / 44,125.3 / 44,939.0 kt GHG
in 2017–2019, air 3,364.1 / 3,393.1 / 3,188.9, land 181.7 / 159.5 / 193.6, and
fishing zero in all three years. Non-residents' fuel on the territory
(`AEMIS_TER_NRES`) is 783.8 kt CO2 in all three years, a flat estimate.

**DK, control sums of the Julia emissions data step (2026-10-19).**
`EmissionsData.jl` writes `model_julia/data/emissions/emissions.csv`.

- **Size and hash.** On 2026-10-22 bunkering and aviation were written per
  industry, and the four economy totals were added. The file is 462,823 bytes and
  byte-identical across two runs, SHA256 `0948DDA3…AAB5FC5`. The nine other
  variables are unchanged, row for row. Before that change it was 455,636 bytes,
  `4828EC3C…134D987` (2026-10-19), and before the reconciliation items 451,505
  bytes, `7738A640…BE2799`.
- **Written 2026-10-22:** `qEmmBunkering_g_d` 30 rows (`iH49`, `iH50`) and
  `qEmmInternationalAviation_g_d` 15 rows (`iH51`), summing exactly to the earlier
  national items; `qEmmTot_g_b` 120 rows and `qEmmTotCO2e_b` 20 rows. 2019 GHG:
  GNA 93,634.9, GNA with LULUCF 94,976.9, UNFCCC 45,865.8, UNFCCC with LULUCF
  47,207.9 kt. Eurostat's totals differ from the sum of their parts by at most
  0.00005 kt per gas and 0.01 kt in CO2e. In t1 every such gap is inside the
  calibration tolerance, `max(1e-6, 1e-4 × value)`; the narrowest margin is the
  PFC total, 1e-5 against 9.9e-5.
- **Rows per variable:** `qEmm_g_d` 1,687; `qEmm_g_m_d` 1,722; `qEmmCO2e_d` 320;
  `qEmmE_g_e_d` 2,660; `qEmmxE_g_d` 1,372; `qEBurned_e_d` 2,660;
  `qEmmBunkering_g` 15; `qEmmInternationalAviation_g` 15; `qEmmBorderTrade_g` 10;
  `qEmmOtherDifferences_g` 30; `qEmmLULUCF_g` 15.
- **Reconciliation items, 2019 GHG, kt:** bunkering 45,132.6, international
  aviation 3,188.9, border trade −792.4, other differences 239.9, LULUCF 1,342.0.
  Residence 93,634.9 minus the first four gives 45,865.8, the inventory without
  LULUCF.
- **2019, whole economy:**
  - reported fossil CO2: 78,399.8 kt;
  - fossil CO2 from fuel: 75,358.8 kt, and not from fuel: 3,041.0 kt;
  - biogenic CO2 from fuel: 18,677.3 kt, against 16,707.6 reported (+11.8 %);
  - reported GHG: 93,634.9 kt;
  - burned fuel: 1,196.6 PJ.
- **Not-from-fuel CO2, 2017–2019:** 3,099.1 / 3,165.4 / 3,041.0 kt.
- **Negative fossil rests in 2017–2019:** 18 kept, the most negative
  `households`/`other` −39.1 kt (2018) and `iC19` −53.4 kt (2018). The limit is
  about −392 to −406 kt.
- **Identities, per account and year:**
  - reported CO2 = from fuel + not from fuel, to 2e-12 kt;
  - each other CO2e part equals its not-from-fuel value exactly;
  - the household purpose split sums exactly to the account.

**DK, Eurostat revised the air account (seen 2026-12-08).** `EmissionsData.jl`
rerun on `origin/julia-implementation` (`50fa4b5`; the step's code unchanged
since 2026-10-23) against the file of 2026-10-22: 3,909 cells differ, all
years. `CH4_CO2E` is 4.8 % lower in every year (2019 GNA 9,362.7 to 8,907.2 kt),
`N2O_CO2E` 3.3-4.7 % higher (2019 5,478.4 to 5,732.0), fossil `CO2` 0.0-0.03 %
lower (2019 78,399.8 to 78,380.3), F-gases unchanged. The UNFCCC totals from
`env_ac_aibrid_r2` are unchanged, so "other differences" absorbs the change
(about 455 kt CH4 a year). Fuel-based cells (`qEBurned_e_d`, `qEmmE_g_e_d`)
and `energy_balance.csv`'s values are unchanged. Negative fossil rests kept:
20 (was 18); biogenic CO2 from fuel against reported 2017-2019: 13.2, 15.9,
11.7 %.

**DK, biomethane in the gas grid is already split out as `P25` (measured
2026-10-22).** From `energy_balance.csv` (`env_ac_pefasu`, `USE`). Most accounts
that use natural gas `P13` also use biogas `P25`, and in nearly all of them the
biogas share `P25 / (P13 + P25)` is the same number in a given year:

- 4.2 % in 2017, 6.9 % in 2018, 10.2 % in 2019;
- 2019 examples: households 22.854 PJ `P13` and 2.587 PJ `P25`; cement `iC23`
  4.370 and 0.495; retail `iG47` 0.707 and 0.080.

So PEFA books the grid's biomethane as `P25` and allocates it to every gas user in
proportion to its gas use. Accounts with biogas of their own have higher shares:
in 2019 farming `iA01` 16.0 %, food `iC10_12` 14.1 %, the refinery `iC19` 26.0 %
and waste `iE37_39` 47.1 %. Energy supply `iD` has 10.0 %, with 26.2 PJ of `P25`
supply. `P25` never appears without `P13`. The boundary accounts carry no `P25`.
The Danish file instead has one product, "Natural gas incl. biogas", and the
GAMS model splits its CO2 with a single share `sBioNatGas` (`emissions.gms:63-67`).

**DK, the natural input `N01` in `ER_USE` (measured 2026-09-28).** It is non-zero
in one cell only: `B` in 2015, 3.57 PJ, against 507.7 PJ of `N01` `USE` in `B`
that year. It is zero in every account in 2016–2019.

**DK, gas is two products in money and one in PEFA (measured 2026-11-04).**
`P13` is supplied by extraction `iB` (115.7 PJ), energy supply `iD` (139.1) and
imports (43.9) in 2019. In money, bulk gas is `B` (`iD` buys `B` for 556 mio EUR)
and grid gas is `D`. DST-filerne have the same two products in 2020: gas from
extraction, bought by gas distribution at 2.8 EUR/GJ, and grid gas incl. biogas,
sold by it at 8.0 and exported at 2.7. All `P25` is supplied by `iD`. `B` holds
quarrying: construction buys `B` for 235 mio EUR with 0.3 PJ of fuel. Numbers in
"The energy key — Julia step 9" below.

**DK, the use table splits `B` into B05–B09 by user (measured 2026-11-09).**
`naio_10_cp1610`, `cp1620` and `cp1630` publish for Denmark, 2015–2022, the
products `CPA_B05` coal, `B06` crude petroleum and natural gas, `B07` metal ores,
`B08` other mining and quarrying, `B09` mining support services, by user and in
all three layers. Construction's 235 mio EUR of `B` (2019, basic) is `B08`
168.8, `B09` 48.8 and `B06` 17.6. Julia-modellen reads only `B`. Other countries
not checked. Numbers in "Eurostat's price data for Denmark, as published" below.

**AT — the one country we would test against, if we test one.**
Input-output 2012–2022. PEFA 2013–2023. Industry resolution: **58 groups**, two
of them multi-member. PEFA publishes every group directly **except `R-U`**, whose
members must be summed, and it does not publish member `L68B`. **0 industries out
of balance 2017–2019.** `SD_IO` published for all 88 accounts, every one zero,
like Denmark. Austria needs no window change and no settings change.

**BE — fails on the window, not on the data.**
Input-output 2012–2016 and 2019–2022; the gap is **2017 and 2018**, where the
use table, margins, product taxes and the payroll slice are all missing while the
supply table is present. It therefore fails `IndustryResolutionData.jl` with the
current 2015–2019 window, and **would build with `first_data_year = 2019` and
`calibration_year = 2021`**. PEFA 2008–2023. At A64 Belgium publishes every
sub-industry cell and balances account by account.

**DE — cannot be built, and no calibration year helps.**
`naio_10_cp1620` and `naio_10_cp1630` return **zero cells for every year, every
unit and every `stk_flow`** — verified without filters, against Denmark's 25,410
cells in the same tables. The use table carries only about 13 product codes. The
supply table is detailed. So Germany has no margin and no product-tax table at
all, which is a source gap, not a window gap.

**ES — same verdict as DE, different detail.**
No margin or product-tax table cells in any year. Use and supply tables are
detailed. `SD_IO` is non-zero for 5 accounts in 2019, the largest being section
`C` at −34.3 PJ, 0.20 % of its use. Spain is where the `SD_IO` fix was proved:
its energy CSV builds, and `iC` 2019 carried a negative discrepancy that
demonstrated the sign convention.

**FI — the best-covered country of the thirteen.**
Input-output **2012–2023, complete**, the only one with 2023. PEFA 2011–2023.
`SD_IO` is non-zero, so Finland is one of the countries the discrepancy fix
covers.

**FR — builds, but at a much coarser grain, and withholds product detail.**
Input-output 2012–2022. Industry resolution: **38 groups, not 64** — `C16+C17+C18`,
`C22+C23`, `C24+C25`, `C29+C30`, `C31-32+C33` are merged, and `A`, `E`, `G`, `H`
stay whole sections. **This is the `C16` case worth remembering:** for Denmark
`C16` is a model industry and section `C` must be dropped as an aggregate; for
France `C16` is part of `iC16_C17_C18` and must itself be dropped. Whether a PEFA
code is an industry or an aggregate is therefore country-dependent, which is why
the mapping cannot use a fixed list. PEFA does not publish `L68B` for France, so
the mapping must prefer a group's own code (`L`) and only sum members as a
fallback. France publishes every sub-industry's **total** use (`N00_P00_R00` sums
exactly to the section, `C` = 4,505,178 TJ in 2019) but withholds single product
cells — hard coal `P08` in `C20`, `C25`, `C27` is 11.5 PJ, 55 PJ in all, **1.2 %
of section `C`**. On its own 38-group resolution 7–9 industries are out of
balance: `iC16_C17_C18` about +42 PJ, `iC20` +12–14 PJ, the rest under 0.4 PJ.
France also needs `SD_SU` for the product balance — without it it is off by
160.9 PJ of `P18` in 2017.

**IT — input-output 2012–2022; balances account by account at A64.**

**LV — cannot be built.** Input-output detail exists only for **2015 and 2020**,
isolated single years with no unbroken window of any length.

**NL — buildable only on a recent window.** Input-output 2021–2023; the product-tax
table is missing before 2021 while the others are present from 2019. PEFA
2014–2023. Would build with a 2021–2023 window.

**PT — input-output 2012–2023, complete.** PEFA 2000–2023, the longest span of
any candidate. `SD_IO` non-zero, so it is covered by the discrepancy fix.

**SE — cannot be built, and the energy account would need construction too.**
Input-output detail exists only for **2015 and 2021–2023**; use, margins and
product taxes are missing 2016–2019, in `MIO_NAC` as well as `MIO_EUR`, so the
unit is not the cause. It fails the team's own first data step at
`IndustryResolutionData.jl:459`, *"use_industry has no usable NACE/CPA
coverage"*. Sweden does publish the symmetric table `naio_10_cp1700` for all
five years, but that is a different object and not what the macro modules read.
PEFA 2008–2023. On the energy side Sweden withholds the **product split
entirely** in sections `A`, `C`, `E`, `G` and `H` — crude oil `P12` 706,575 TJ
and biomass `P23` 231,611 TJ in `C` show `:` for every sub-industry, while the
sub-industry totals are published. Filling that would need an **observed** prior,
not a uniform one: `nrg_bal_c` fuel use by industrial sub-sector is the best
candidate, a neighbour such as FI the next best. An earlier Sweden build lost
917 PJ to server-side filtering, which is where the *"absence is not zero"* rule
comes from.

**CZ — out of scope since 2026-09-11, and it fails anyway.** The PEFA refresh
aborts in 2015–2016: section `A` supply is not reported, about 130 PJ.

**All 27 member states** publish `env_ac_pefasu` and `env_ac_ainah_r2` complete
for 2015–2019 at NACE section grain with the same household purpose split. `AL`
publishes no calibration year; `MK`, `RS` and `TR` are partial.

### The energy module's own country sweep, at NACE section grain (2026-09-11/14)

Run before the merge, when the account was still 21 sections and the scope was 13
countries. It stands as the record that the energy code is country-generic: the
code holds four numeric literals and no hard-coded `"DK"`.

| check | result across the 13 |
|---|---|
| coverage, vocabulary, purpose shares, permitted accounts, IO labels | **13 of 13 pass** |
| data step, real code, one process per country | **13 of 13 write their CSV** (2026-09-14) |
| data-step balance from 2017 | 13 of 13 — `SE` fails 2015 only, outside the asserted window |
| model balance on the real CSVs, t1 and 2017–18 | **13 of 13**, worst 0.0003 PJ — 10 of 13 before the `SD_IO` fix, `ES` 17.14 PJ out |
| full calibration, Spain's energy account on the Danish macro model | **feasible**, 9,599 / 69,155 as predicted, zero-shock passes |
| mask fill | every filled cell is a reported zero in all 13 |

The `SD_IO` fix covers `ES`, `FI` and `PT`. `SE` passed only because the balance
is asserted from `calibration_year - 2`. These verdicts are at section grain; the
A64 re-measurement is in the per-country entries above.

## Pilot results — JRC-IDEES for the purpose dimension (2026-07-30)

Pilot (next-steps item 3) is complete. Artifacts:
`data/preprocessing/scripts/download_jrc_idees_dk_2023.py`,
`reconcile_jrc_idees_dk_2020.py`, the preserved country archive and extracted
workbooks in `data/preprocessing/data/jrc_idees_2023_raw/`, and the 14-sheet
comparison workbook
`data/preprocessing/data/jrc_idees_dk2020_purpose_reconciliation.xlsx`.

### Access and coverage verdict

The current edition is **JRC-IDEES-2023 v1**, issued in late 2025 with 2026
technical documentation. It is an official JRC analytical database, open under
**CC BY 4.0**, with direct anonymous country ZIP downloads (no login and no API
query parameters). It covers all EU-27 Member States plus the EU aggregate,
annually for **2000–2023**, so Denmark 2020 is available.

Official sources retrieved 2026-07-30:

- catalogue: https://data.jrc.ec.europa.eu/dataset/1f0b480c-6d21-4d95-897d-20c7ca33df6f
- DK archive: https://jeodpp.jrc.ec.europa.eu/ftp/jrc-opendata/JRC-IDEES/JRC-IDEES-2023_v1/JRC-IDEES-2023_DK.zip
- technical report: https://publications.jrc.ec.europa.eu/repository/handle/JRC144707
- IDEES overview: https://joint-research-centre.ec.europa.eu/scientific-tools-and-databases/potencia-policy-oriented-tool-energy-and-climate-change-impact-assessment/jrc-idees_en

The industry file reports 11 sectors and 21 subsectors mapped to NACE Rev. 2,
with 6–11 processes per subsector. It distinguishes process-specific uses and
five cross-cutting non-process uses: lighting, air compressors, motor drives,
fans/pumps, and low-enthalpy heat. Carriers include solids/coke, petroleum
groups, gas/biogas, derived gases, biomass/waste, distributed steam,
solar/geothermal, ambient heat, and electricity. Crucially, JRC describes the
fine end-use split as an **analytical estimate** constrained to sector-level
Eurostat energy balances, not as independently observed statistics.

### Denmark 2020 reconciliation

On the broad mapped-industry boundary, IDEES reports **96.610 PJ** versus GREU
**129.636 PJ**. This −25.48% headline is not like-for-like because GREU assigns
resident industries' own-account transport to those industries. Excluding
GREU's 20.999 PJ transport purpose gives the closer comparison:
**96.610 vs 108.637 PJ (−12.028 PJ, −11.07%)**. Remaining differences include
territory versus residence accounting and unavoidable industry aggregation.

The useful result appears one level higher than GREU's exact categories:

- **Combined process envelope:** IDEES normal/special proxies total
  **93.116 PJ** versus GREU `process_normal + process_special + in_ETS`
  **90.360 PJ**: +2.756 PJ (**+3.05%**).
- **Heating:** IDEES low-enthalpy heat is only **3.494 PJ** versus GREU
  **18.277 PJ** (−80.88%). It is the closest direct concept, but too narrow to
  use as an exact mapping.
- **Normal process:** 66.626 PJ is a constructed residual, not a source field.
- **Special process:** 26.489 PJ is an assumption-based pilot proxy (process
  energy in metallurgical/mineralogical IDEES sectors, excluding cross-cutting
  uses). GREU has 5.764 PJ, showing that this proxy is far too broad without a
  process-code concordance.
- **Transport:** IDEES has a detailed transport workbook by mode, but cannot
  allocate own-account transport back to the industries using it.
- **`in_ETS`:** IDEES has no ETS-status dimension. Public Union Registry/EUTL
  installation data is still required, followed by installation→NACE/GREU
  mapping. Do not infer ETS status from an IDEES process name.

Sector totals support the underlying source quality: food differs by −1.09%,
chemicals +0.65%, and non-metallic minerals +0.17% on direct broad mappings.
The mismatch is mainly in translating the technical end-use taxonomy into
GREU's policy/accounting taxonomy, not in the main industrial energy totals.

### Household role relative to PEFA

PEFA remains the right household **control total** because it is already on the
physical-account boundary and publishes `HH_HEAT`, `HH_TRA`, and `HH_OTH`.
IDEES Residential excludes household transport but gives richer building/end-use
detail. For Denmark 2020:

- IDEES residential heating = **148.617 PJ** versus GREU 147.284 PJ (+0.91%);
- IDEES other/appliances = **30.422 PJ** versus GREU 32.179 PJ (−5.46%);
- residential subtotal excluding transport = **179.040 PJ** versus GREU
  179.463 PJ (−0.236%);
- IDEES residential + PEFA transport = **253.597 PJ**, only −0.064 PJ
  (−0.025%) from GREU's total.

Recommended design: retain PEFA household totals and use IDEES only as an
optional split key for space/water heating, cooking, cooling, appliances, and
lighting. Do not silently combine the two boundaries without recording the
hybrid construction.

**Verdict:** IDEES passes the hard public-access, EU-wide, vintage and
reproducibility tests. It materially narrows the `purp` gap but does **not**
close it as a direct-download replacement. The next implementation step is an
owner-approved IDEES-process→GREU-purpose concordance, tested with EUTL for ETS
coverage and PEFA as the balancing control.

## Pilot results — Union Registry / EUTL vs `ets.xlsx` (2026-07-30)

Artifacts: `download_eea_eutl_2026.py`,
`download_euetsinfo_nace_2026.py`, `reconcile_eutl_dk_2020.py`, preserved raw
deliveries and provenance under `data/preprocessing/data/eea_eutl_2026_raw/`
and `euetsinfo_nace_2026_raw/`, and the 13-sheet workbook
`data/preprocessing/data/eutl_dk2020_reconciliation.xlsx`.

### Public access, licence and coverage

The current official sources pass the hard feasibility tests:

- The European Commission Union Registry public site exposes stable,
  anonymous daily bulk GZIP-CSV files for the operator master and annual
  installation compliance records. No login, cookie, API key or page scraping
  is required. The files retrieved 2026-07-30 have snapshot date 2026-07-30.
- The EEA **July 2026** EU ETS release was published 2026-07-08, is based on a
  2026-07-01 Union Registry extract, and covers 2005–2025. Its anonymous bulk
  ZIP adds activity-code documentation, quality notes and country-level auction
  volumes. The EEA metadata states **CC BY 4.0**, European Commission/EEA
  copyright, and no limitations on public access.
- The daily files contain all 27 EU Member States (and five other registry
  codes), years 2005–2025, and Denmark 2020. The workbook validates every EU-27
  code and the official installation totals against the independent EEA
  aggregates.

Official URLs (retrieved 2026-07-30; bulk query parameters: none; local filter
`REGISTRY_CODE=DK`, `PERIOD_YEAR=2020`):

- public site: https://union-registry-data.ec.europa.eu/
- operator master: https://dlsclimabi.blob.core.windows.net/public-data/eutlpublic/extracts/_all_extracts/operator/operators_daily.csv.gz
- installation-year data: https://dlsclimabi.blob.core.windows.net/public-data/eutlpublic/extracts/_all_extracts/operators_yearly_activity/operators_yearly_activity_daily.csv.gz
- EEA catalogue: https://www.eea.europa.eu/en/datahub/datahubitem-view/98f04097-26de-4fca-86c4-63834818c0c0/file
- EEA release alias: https://sdi.eea.europa.eu/data/a94a5d68-9973-4e2c-9a7a-fd7690ec3473

### Denmark 2020 reconciliation

The source confirms that `ets.xlsx` was built from installation-level registry
records. Current public data versus GREU:

- **verified emissions:** 11,039.385 vs 11,038.641 kt CO2e, **+0.744 kt
  (+0.0067%)**. Stationary emissions are unchanged at 10,832.424 kt; the whole
  difference is a later aviation revision;
- **free allocation:** 6,783.620 vs 6,783.462 thousand allowances,
  **+0.158 thousand (+0.0023%)**;
- **“bought allowances”:** 5,348.399 vs 5,348.293 thousand,
  **+0.106 thousand (+0.0020%)**. There is no purchase field: the GREU number
  is reproduced by calculating `max(verified emissions − free allocation, 0)`
  per installation and then summing. This is a minimum positive-shortfall
  proxy, not observed buying; banking, transfers and sales are invisible;
- **implied cost:** GREU's 1.2399006 bn DKK implies a uniform
  **231.831091 DKK/t** applied to that shortfall. Applying the same assumption
  to the current source gives 1.239925 bn DKK. The Registry contains no tax,
  transaction-price or annual EUA-price field;
- **auctioned/sold allowances:** EEA reports 6,845.500 thousand for Denmark
  (stationary + aviation). This is a direct country total, not an
  installation/industry allocation and not equivalent to the 5,348.399
  thousand shortfall proxy;
- **surrendered units:** 11,034.625 thousand are directly reported, but surrender
  does not identify whether units were bought, banked or transferred.

The source uses `-1` for missing/not-applicable values; the reconciliation turns
these into zero only in explicit `*_usable` columns. It includes stationary and
aviation records carrying 2020 compliance values, excludes maritime/ETS2
placeholders, and retains historical allocations even where a current aviation
exclusion flag is set. This scope is what reproduces GREU.

### Installation → NACE/GREU verdict

The official Registry publishes **ETS Annex I activity codes, not NACE**. EEA's
4,327-row translation file maps legacy ETS codes 1–9 to newer ETS codes 20–43;
it does not turn activities into NACE. The broad code `20` (“combustion of
fuels”) alone covers 336 Danish records and 7,244.759 kt in 2020, spanning
electricity, heat and many manufacturing users, so using it as an industry code
would be wrong.

The best public EU-wide bridge found is the secondary EUETS.INFO/Zenodo v2
package (https://doi.org/10.5281/zenodo.21414185), CC BY 4.0 for the
compilation. It derives installation NACE from the Commission's 2015/2020
carbon-leakage-list files. For the 375 DK 2020 ETS1 records used here it covers
356 records (**94.93%**) and 10,772.880 of 11,039.385 kt (**97.59%**).
The uncovered 19 records carry 266.505 kt and 377.544 thousand free allowances.
All available NACE codes map to existing A64/GREU connected clusters, but the
bridge remains unsuitable as an authoritative production map: it is secondary,
historical, partial, and the A64→GREU relation is often many-to-many. Diagnostic
cluster differences (e.g. food +64.356 kt, waste −47.039 kt) show why names or
activity codes must not be used to fabricate classifications.

### `in_ETS` verdict

**The purpose gap is not closed.** EUTL proves ETS membership and reports
emissions/allowances, but `energy_and_emissions.purp=in_ETS` requires **PJ by
industry, energy product and mutually exclusive GREU purpose**. EUTL has no fuel
consumption, heat content, product or energy-use field. Building `in_ETS` needs:

1. a maintained installation→NACE/GREU concordance;
2. a way to assign each installation's regulated emissions to fuel/product and
   energy use, using fuel-specific emission factors and process-emission rules;
3. reconciliation to PEFA/IDEES energy controls and explicit treatment of
   non-energy process emissions, biomass and installations with multiple uses;
4. model-side rules preventing double counting with `process_normal` and
   `process_special`.

EUTL is therefore a strong policy/compliance constraint, not a direct physical
energy-purpose dataset.

## Pilot results — monetary energy and basic→purchaser valuation (2026-07-30)

Artifacts: `download_energy_money_sources_dk_2020.py`,
`reconcile_energy_money_dk_2020.py`, preserved raw deliveries and access probes
under `data/preprocessing/data/eurostat_energy_money_raw/`, and the 22-sheet
workbook `energy_money_dk2020_feasibility_gap.xlsx`.

### What the model-ready construction must contain

For each country/year, a full construction must jointly produce physical
energy-product × user flows; basic values; wholesale, retail, and motor-vehicle
sales margins; `ener_tax`, `co2_tax`, `so2_tax`, `nox_tax`, and `pso_tax` (or an
explicitly approved replacement taxonomy); VAT; purchaser values; and the
energy-only long-format IO table. The key distinction from the spreadsheet
presentation is:

- `read_data.py` stacks all component columns into `EnergyBalance`.
  `data_from_GR.gms` explicitly sums `base`, the three margins, five taxes and
  VAT to form total energy value. It also tests the energy IO against basic
  production/imports, rerouted margins, the `TaxSub` primary-input row, and the
  `Moms` VAT row. Those components and the energy IO are therefore **model
  requirements**, not presentation.
- `purch` is read and stored but deliberately excluded from the GAMS
  `ebalitems_totalprice` set to avoid double counting. It is a derived
  reconciliation/presentation field once all components exist.
- The matrix workbook is an unread pivot view. The long-format energy IO is the
  consumed input and must be regenerated.

### Official-source access and EU-27 coverage

All downloads were anonymous and machine-readable except the official TAXUD
reference tables, which are anonymous PDFs. Retrieval date is 2026-07-30.
Eurostat files are subject to its reuse policy; the Commission petroleum and
TAXUD pages do not state a dataset-specific CC licence, so the audit records the
Commission legal notice/reuse policy rather than claiming CC BY.

- `env_ac_taxind2`: 27/27 countries have 2020 observations. It supplies energy
  and CO2-related tax **payer totals** by NACE, not product rates.
- `nrg_pc_204_c`/`205_c`: electricity components have 27/27 coverage.
  `nrg_pc_202_c`/`203_c`: gas components have only 24/27 household and 25/27
  non-household coverage. Missing combinations also have no observations in
  the live 2015–2024 probe.
- `naio_10_cp15`/`cp16`: 26/27 countries have 2020 observations; Bulgaria is
  absent throughout the 2015–2024 probe. This alone prevents a uniform
  all-country pipeline based solely on national SUT valuation tables.
- The EC Weekly Oil Bulletin is a downloadable XLSX with weekly history from
  2005 onward for road fuels and selected petroleum products, including 2020.
  It is product/market-segment evidence, not a complete energy-account price
  table.
- The archived TAXUD energy excise PDF found is situation 2021-07-01 (nearest
  stable rate table, not exact 2020). The VAT PDF is exact at 2020-01-01 and
  confirms Denmark's 25% standard rate. Rate schedules still require taxable
  quantities, exemptions, business/household incidence and VAT recovery rules.

Official URLs and exact query filters are in the raw README, manifest and
workbook `source_register`.

### Denmark-2020 quantitative feasibility result

**Verdict: no model-ready monetary energy input can be produced directly from
public EU-wide fields.** The existing PEFA pilot directly covers 2,237.794 of
2,251.550 PJ (99.389%) on the comparable physical boundary. For money:

- **0 of 862 nonzero GREU use rows (0%)** has all required monetary components
  directly observed at the needed product × user × purpose grain.
- Exact product-family price controls for electricity, road petrol and road
  diesel cover **337.775 PJ (15.002%)** and, as a Danish validation benchmark,
  **51.438 of 208.562 bn DKK purchaser value (24.663%)**.
- Adding GREU's mixed `natgas_incl_biongas` to the natural-gas control raises
  the envelopes to **481.430 PJ (21.382%)** and **63.794 bn DKK (30.588%)**,
  but this is only a near-match because Eurostat natural gas does not include
  the biogas distinction in the GREU product.
- National SUT broad energy CPA products close their published identities:
  `TS_PP = TS_BP + D21X31 + OTTM` and purchaser supply equals use (maximum
  residual effectively zero). This validates them as controls, not as cells:
  `OTTM` combines margins and `D21X31` nets product taxes/subsidies.
- The Danish targets themselves reconcile: purchaser component identity closes
  to 3.6e-15 bn DKK; energy-IO totals, production rows and use columns close
  within 0.00196 bn DKK (source rounding). Detailed differences are retained in
  the workbook rather than hidden.

The only defensible next design is a transparent construction that labels:
direct source fields; derived identities; owner-approved allocation rules;
calibration controls/residuals; and unavailable concepts. Danish target shares
may be used as validation benchmarks, but using them as allocation keys would
make the method Danish-dependent and must not be called EU-generic.

## Pilot results — PRODCOM and waste statistics for Sweden's residuals (2026-07-31)

Two parallel pilots characterized the two largest remaining pieces of Sweden's
unmatched monetary residual. Artifacts:
`data/preprocessing/scripts/download_prodcom_se_2020.py`,
`reconcile_prodcom_se_2020.py`, `probe_prodcom_endpoint_2026_07_31.py`,
`download_waste_stats_se_2020.py`, `analyze_waste_stats_se_2020.py`; raw
deliveries with manifests under `data/preprocessing/data/prodcom_raw/SE/2020/`
and `waste_stats_raw/SE/2020/`; workbooks
`prodcom_se2020_c16_reconciliation.xlsx` and
`waste_stats_se2020_e37e39_feasibility.xlsx`. All EUR→SEK conversion uses the
verified 2020 average 10.4848 from `ert_bil_eur_a` (an earlier note citing
10.4867 was wrong).

### PRODCOM — `CPA_C16` is ≥98.5% non-energy

- **Access correction:** `prc_stapro` returns HTTP 404 on both the main
  statistics API and the SDMX registry; the legacy Comext code `ds-056120` is
  also decommissioned. PRODCOM is served only through the **Comext**
  dissemination API as dataflow **`DS-059358`** ("Sold production, exports and
  imports", PRODCOM list CPA 2.1 vintage — correct for 2020; `DS-059367` is
  the CPA 2.2 successor). Indicators include PRODVAL, EXPVAL, IMPVAL (EUR)
  with explicit confidentiality flags. Export value by 8-digit PRODCOM code is
  directly available.
- **EU-27 coverage:** all 27 member states present (Comext uses `GR` for
  Greece). Pellet *production* value is confidential/suppressed in 5 of 27
  (BE, IE, NL, PT `:C`; SE itself `:U`); export values have no suppression.
- **Sweden 2020, NACE division 16** (63 of 113 codes with data): sold
  production 7.802 bn EUR = 81.807 bn SEK (9 codes suppressed `:U`); exports
  3.799 bn EUR = 39.827 bn SEK (no suppression). Energy-relevant codes
  (16102503/05 wood chips/particles, 16291500 pellets/briquettes; fuel wood is
  CPA 02.20.14 forestry, outside PRODCOM's manufacturing scope): 7.6% of
  observed production (chips-only lower bound — Sweden's pellet production
  value is suppressed, odd for one of Europe's largest producers) and
  **1.15% of exports** (43.5 M EUR ≈ 0.456 bn SEK).
- **Residual verdict:** PRODCOM division-16 exports match the SUT export
  control almost exactly (ratio 0.979), so the export split is credible:
  ~0.47 bn of the 40.665 bn SEK export residual, ~0.63 bn (~1.5%) of the whole
  42.763 bn SEK `CPA_C16` residual, is plausibly energy-relevant — and that
  treats *all* chips as fuel although much Swedish chip output feeds
  pulp/particleboard. **PRODCOM can serve as an EU-wide splitting key for
  `CPA_C16` export/production controls** (use shares, not levels: PRODVAL is
  ex-works, EXPVAL is FOB, vs SUT purchaser prices; list vintages change codes
  between years; production-value confidentiality makes the export split the
  robust one).

### Waste statistics — `CPA_E37-E39` is ≥85% non-energy, and irreducible

Five sources probed (all live-verified 2026-07-31):

- `sbs_na_ind_r2` (SBS, 2008–2020 series; the new `sbs_ovw_act`/`sbs_sc_ovw`
  start only in 2021): SE 2020 down to 4-digit NACE, EU 25/27 (CY, IE suppress
  E38). E37+E38+E39 production = 52.99 bn SEK (88% of the control), split
  sewerage 13.0% / waste 83.6% / remediation 3.4%; inside E38: collection
  18.0, treatment/disposal 6.36, **materials recovery 19.9 bn SEK** (materials
  trading, not energy). Incineration detail E3821/E3822 is suppressed for SE.
- `env_wastrt`: energy recovery (R1) takes 50.0% of Sweden's non-mineral
  treated waste (8.77 Mt); incineration without energy recovery is negligible.
  EU 26/27.
- EPEA (`env_ac_pepsgg1`/`env_ac_pepssp1` — note `env_ac_epneec` does not
  exist): EU 27/27. Waste-management (CEPA3) output: government 26.69 bn,
  specialist producers 32.38 bn SEK — of which 16.06 bn is *secondary*
  activity of firms whose principal business is elsewhere, corroborating that
  waste-to-energy money sits outside E37-E39. Sweden reports **zero**
  observations of `EPS_REC_BYPR` (by-product revenue) — exactly the item that
  would directly measure energy-by-product income.
- `env_ac_egss2` (EGSS): EU 26/27 (LU absent). Within NACE section E,
  renewable-energy production (CReMA 13A) output is **1.004 bn SEK** — the
  only direct monetary measure of energy output inside section E.
- `nrg_bal_c`: 78.3 PJ of waste fuel goes to electricity/heat, but 100% is
  burned in **main-activity producer plants classified in NACE D35** — the
  energy revenue accrues to D35, not E38. This resolves the paradox of huge
  physical energy recovery next to tiny E38 energy revenue.

**Bounded estimate:** energy-relevant share of the 60.156 bn SEK supply-side
control is **1.0 bn SEK central (1.7%) to 8.9 bn SEK deliberately-generous
upper bound (14.8%)** (upper bound double-counts all treatment/disposal gate
fees plus waste fuel valued at 20 SEK/GJ although Swedish waste fuel trades
near zero or negative). **Verdict: characterizable, not allocatable** — no
EU-wide source provides the product-level split needed to move money onto
energy rows, so the recommendation to colleagues is to accept `CPA_E37-E39`
as a permanent disclosed non-energy residual, optionally annotated with the
~1.0 bn SEK documented energy ceiling.

### Gotchas for future pulls

- PRODCOM lives on the Comext API, not the main dissemination API; both
  `prc_stapro` and `ds-056120` are dead.
- Sweden reports chips under 16102503/05, not the 16102303/05 codes some list
  vintages use; 25 legacy codes report zero production but positive exports —
  vintage artifacts, no double counting detected.
- `naio_10_cp15`'s codelist advertises finer `E37`/`E38` industry codes that
  carry no values for Sweden — a codelist mirage.
- EPEA CEPA2+CEPA3 output (72.7 bn SEK) legitimately *exceeds* the 60.156 bn
  SUT control because EPEA counts waste/wastewater services produced outside
  E37-E39.

## Pilot results — `nama_10_a64_e` employment vs `employed.xlsx` (2026-07-31)

First pilot of the post-monetary-core phase (parameterizing the remaining
`read_data.py` inputs, smallest first). Artifacts:
`data/preprocessing/scripts/download_employment_dk_2020.py`,
`reconcile_employment_dk_2020.py`; raw JSON-stat deliveries with manifest and
README under `data/preprocessing/data/employment_raw/DK/2020/` (includes the
SE-2020 pull and the EU-27 coverage probe); 8-sheet workbook
`data/preprocessing/data/employment_dk2020_reconciliation.xlsx`.

### What the model actually consumes (inspected, not assumed)

`employed.xlsx` is one sheet: `year, indu, type, employed, hours` — 57 GREU
industries × employees/self-employed × **2019–2020 only**; `employed` in
persons, `hours` in thousand hours. `read_data.py` uses surprisingly little:

- line 351: only the **hours ratio** self-employed/employees per industry, to
  upscale the wage sum for independents' imputed labour income;
- lines 358–359/686: `employed` summed over all industries and both types to
  a **single national scalar** `nEmployed(t)`.

Per-industry head counts are never used individually; no FTE concept appears.
So the load-bearing requirement is hours × employees/self-employed by
industry, which is exactly what `nama_10_a64_e` publishes (`EMP_DC`,
`SAL_DC`, and directly `SELF_DC`; units THS_PER and THS_HW).

### Denmark 2020 reconciliation (28 concordance clusters)

- **Hours: essentially exact.** National totals 3,982,709 thousand hours both
  sides (−0.000%); employees and self-employed hours totals also exact; 24 of
  28 clusters match to the rounding digit.
- **Persons: uniform +3.52% concept gap** (2,970,850 Eurostat vs 2,869,924
  Danish; employees +3.59%, self-employed +2.35%). Not a unit error — the
  exact hours match proves both sides are DST national accounts. The Danish
  `employed` column is on a non-standard person concept (colleague question);
  it only affects the scalar `nEmployed`, not the wage imputation.
- **Cluster exceptions are boundary issues, not data errors:** cluster L
  hours +180.1% / persons +194.3% — the known L↔68203 real-estate boundary
  (third pilot to hit it), mirrored by business services (−8.9% hours); and
  the public cluster O+P+Q86+Q87_88+R90-92 concentrates the persons-concept
  gap (persons +7.4%, hours only +1.9%). All other clusters: hours within
  ±0.02%.

### EU-27 coverage and Sweden

16 of 27 member states are complete for all six na_item × unit combinations
at A64. Gaps: **DE, FR, BE, BG, LT publish hours only at ~A38 level** (EE
section level; LU/MT partial in both units); HU/FI/LT/EE suppress some
`SELF_DC` cells but always publish `SAL_DC`, so self-employed is recoverable
as EMP−SAL. **Sweden:** 57/63 mapped A64 codes; C20, C21, H52, H53, M71, M72
are suppressed in all combinations, with parent aggregates published, so pair
residuals are derivable (C20+C21 = 29k persons, H52+H53 = 105k,
M71+M72 = 167k) but the within-pair split needs an external key (e.g. SBS
employment). C20/C21/H52/H53 are single-industry GREU clusters, so an SE
build is coarser there.

### Verdict

**The "OK" hypothesis holds, with two qualifications.** For Denmark the
source reproduces the input essentially perfectly on the load-bearing hours
content. A generic EU build needs: (1) the same A64→GREU coarse-cluster
handling as all pilots plus the unresolved L↔68203 split; (2) for the six
hours-at-A38 countries, distributing aggregate hours over A64 persons shares
(mild: only the self/employee hours *ratio* enters the model); (3)
SELF = EMP − SAL where suppressed; (4) SE-style suppressed-code residual
handling. Also noted: `employed.xlsx` covers only 2019–2020, so the EU
replacement only needs those years.

### Correction to earlier entries (2026-07-31)

Earlier pilot sections say the concordance yields "24 clusters". The FIGARO
pilot's own mapping artifact contains **28 mapped clusters** (+1 unmapped
`U`), and this pilot's 28 match that artifact exactly. The "24" in the FIGARO
and PEFA prose is a doc inaccuracy, not a methodology difference; the numbers
of *coarser* clusters (7) and covered industries quoted there are unaffected.

## Pilot results — `env_ac_aibrid_r2` vs `emissions_bridge_items.xlsx` (2026-08-17)

Second pilot of the parameterization phase. Artifacts:
`data/preprocessing/scripts/download_emissions_bridge_dk_2020.py`,
`reconcile_emissions_bridge_dk_2020.py`; raw JSON-stat deliveries with
manifest and README under
`data/preprocessing/data/emissions_bridge_raw/DK/2020/` (DK + SE pulls,
EU-27 coverage probes, and an `env_air_gge` CRF4 cross-check); 7-sheet
workbook `data/preprocessing/data/emissions_bridge_dk2020_reconciliation.xlsx`
(16/16 internal checks pass).

### What the model actually consumes (inspected, not assumed)

`emissions_bridge_items.xlsx` is one sheet, 3 rows for 2020 only
(`bord_trade`, `internat_transp`, `lulucf`) × gas columns
(`ch4`, `co2_bio`, `co2_xbio`, `n2o`, `co2_eq`), thousand tonnes.
`read_data.py:379-403,694-696` uses:

- `lulucf` row → `qEmmLULUCF[t]`, **CO2-eq only**;
- `bord_trade` row → `qEmmBorderTrade[em,t]` per gas (`co2_bio` is NaN and
  dropped);
- **`internat_transp` is read but never exported to GAMS** — dead weight,
  like per-industry head counts in the employment pilot. The model computes
  its international-transport bridge terms (bunkering, international
  aviation) from the energy balance itself (`data_from_GR.gms:583-586`,
  `emissions.gms:105-111`), and at `data_from_GR.gms:586` also nets
  international road diesel (industry 49509) and international aviation jet
  fuel (51009) bunkering out of `qEmmBorderTrade`.

Unit/GWP identity verified on both sides: Danish `co2_eq` =
`co2_xbio + 28·ch4 + 265·n2o` **exactly** on all three rows (AR5 GWP100),
and Eurostat's `CH4_CO2E/CH4` and `N2O_CO2E/N2O` ratios equal the same
factors.

### Denmark 2020 reconciliation

One dataset covers all three Danish rows: `env_ac_aibrid_r2`'s `indic_env`
dimension carries both the residence adjustments (`AEMIS_RES_ABR_*`
residents abroad, `AEMIS_TER_NRES_*` non-residents on territory, by mode
fishing/land/water/air) and a LULUCF block (`LULUCF` = `FORL` + `CRL_GRL` +
`LULUCF_OTH`). No second dataset is needed.

- **Net residence adjustment: matches to ≤0.05% per gas.** Danish
  `bord_trade + internat_transp` vs Eurostat `AEMIS_RES_ABR −
  AEMIS_TER_NRES`: CO2 −0.006% (38,482.0 vs 38,484.2 kt), CO2-eq −0.006%,
  CH4 +0.027%, N2O −0.049%.
- **The two-row split is a Danish national definition, not reproducible
  from Eurostat's mode split — and quantified as a pure reclassification.**
  Denmark books international road hauliers under `internat_transp`;
  Eurostat books all road under land transport. The offsets cancel:
  `bord_trade` exceeds EU net-land by +361.0 kt CO2 while
  `internat_transp` falls short of EU net-(water+air+fishing) by −363.2 kt
  (difference = the 2.2 kt net discrepancy). Since `internat_transp` never
  reaches GAMS, the practical question is only how to build `bord_trade`:
  EU net land transport is the natural proxy, with the international-road
  component handled consistently with the model's own netting at
  `data_from_GR.gms:586` (method decision noted for the build, not a data
  gap).
- **LULUCF: exact concept match, numbers differ by inventory vintage.**
  aibrid `LULUCF` equals the UNFCCC inventory sector `env_air_gge` CRF4
  cell-for-cell (0.0 diff, all gases), and aibrid `AEMIS_TER_LULUCF` equals
  the inventory total `TOTXMEMO` exactly. The Danish file's LULUCF CO2-eq
  is +17.7% above the current inventory (1,292.1 vs 1,097.4 kt) with CO2
  +41%, CH4 −21%, N2O −12% — the Danish file was built from an earlier
  UNFCCC submission, and LULUCF recalculations between submissions are
  routinely this large. Same phenomenon expected for `government_finances`
  (concept-not-number).

### EU-27 coverage and Sweden

**Complete.** All 27 member states publish every key GHG cell
(`AEMIS_RES`, `AEMIS_RES_ABR`, `AEMIS_TER`, `AEMIS_TER_NRES`, `LULUCF`) in
`env_ac_aibrid_r2` for 2020, and all 27 publish the `env_air_gge` CRF4 GHG
total. Sweden's full 2020 slice is delivered with all three key indicators
present. This is the first pilot with zero coverage gaps.

### Verdict

**OK confirmed — the strongest pilot so far.** The load-bearing content
(`bord_trade` per gas, LULUCF CO2-eq) is available for all EU-27 from one
dataset, with the net adjustment reconciling to ≤0.05% and only two
build-time notes: (1) derive `bord_trade` from net land transport (the
row-split definition), (2) accept inventory-vintage differences on LULUCF
levels. A 2020-only build suffices: like `employed.xlsx`, the Danish file
carries a single year.

## Pilot results — `gov_10a_main` vs `government_finances.xlsx` (2026-08-17)

Third pilot of the parameterization phase. Artifacts:
`data/preprocessing/scripts/download_government_finances_dk_2020.py`,
`reconcile_government_finances_dk_2020.py`; raw JSON-stat deliveries with
manifest and README under
`data/preprocessing/data/government_finances_raw/DK/2020/` (DK + SE pulls of
`gov_10a_main` and `gov_10a_taxag`, EU-27 coverage probes for both, TE year
probe); 8-sheet workbook
`data/preprocessing/data/government_finances_dk2020_reconciliation.xlsx`
(15/15 internal checks pass). The `na_item` concordance was seeded from the
colleague's reference module `data/read_eurostat_data/government_data.py`.

### What the model actually consumes (inspected, not assumed)

`government_finances.xlsx` sheet `gov_fin`: 34 rows for 2020 only, bn DKK,
government transactions by ESA code (`trans_esa`) split into
`exp`/`rev`/`exp_eu`/`rev_eu`. `read_data.py:427-553` builds ~28 scalar time
series from it (`vG`, `vTrans`, `vtVAT`, `vtDirect`, `vtPAL`, `vtCorp`,
`vGovInv`, ...). No industry dimension anywhere. Two quirks: the "disagg"
read at line 545 actually re-reads sheet 0 (the two `tax_direct_other_labor`
rows are distinguished by `trans_txt`), and the `gov_fin_disagg` sheet
(cons_publ split into its 8 ESA components, with DST statbank provenance) is
never consumed.

### Denmark 2020 reconciliation — exact, contrary to expectation

The mapping doc predicted concept-not-number match because the Danish values
come from MAKRO. **In fact every mappable row reconciles to the third
decimal (bn DKK)** once four re-readings are applied, with a single
exception: interest revenue (`D41REC` 14.337 vs Danish 14.249, +0.088 bn,
+0.62%), which is also the entire net-lending gap (B9 8.434 vs Danish
rev−exp 8.348). MAKRO passes national-accounts levels through unchanged for
this input. Highlights (bn DKK, Danish = Eurostat exactly unless noted):
P3 576.099, D3PAY 75.463, D41PAY 12.058, P51G 82.871, NP −3.954, D9PAY
13.916, D211 231.650, D29REC 51.888, D61REC 20.123, D91REC 6.676, P51C
61.862, D7REC 24.009, D92_D99REC −5.53, and the total exp/rev sums 1220.039
/ 1228.387.

The four re-readings (all verified numerically, not assumed):

1. **PAL is a household tax in Eurostat.** Danish `tax_direct_corp` =
   `D51B_C2` exactly (67.720); the pension-yield tax (~48.3 bn) sits inside
   `D51A_C1` "taxes on individual/household income *including holding
   gains*". `source + other_labor + pension` = `D51A_C1 + D51D` to 0.001.
   PAL cannot be recovered as a separate series from `gov_10a_taxag` alone.
2. **The Danish "D214" row is really D212 + D214.** `tax_indirect_products`
   87.831 = taxag S13 `D212` (37.396, import excises recorded in S13) +
   `D214` (50.435). The separate `rev_eu` `tax_import` row (3.089) is the
   S212 slice of D212 (duties collected for the EU) — also exact.
3. **D42–D45 detail is not delivered for DK.** Danish dividends +
   quasi-corp + rent (6.288) = `D42_TO_D45REC` exactly, but the D421/D422/
   D45 detail `read_data.py` consumes separately (`vtDividends`,
   `vGovRevQuasi`, `vGovRent`) needs another source (candidate:
   `nasa_10_nf_tr` D42/D45 for S13) or a fixed split.
4. **The disagg sheet stores signed contributions** to the P3 formula; with
   signs applied all 8 components match `gov_10a_main` exactly.

Tax detail generally: for DK the main dataset does *not* deliver
`D211REC`/`D51A_C1REC`/`D59REC` despite the codes existing — the reliable
tax source is `gov_10a_taxag` (S13, plus S212 for EU-collected duties),
whose totals tie back to the main dataset's `D2REC`/`D5REC` identities
exactly.

### The genuine structural gaps (not number gaps)

- **Domestic/RoW counterpart splits.** Four Danish row pairs
  (`transfer_to_hh`/`transfer_to_row`, `transfers_from_dom`/`_row`,
  `cap_transfer_to_dom`/`_row`, `cap_transfers_from_dom`/`_row`) have no
  counterpart dimension in `gov_10a_main`. The partial published items do
  not close it: `D9PAY_S2`/`D9REC_S2` carry no value for DK 2020, and the
  EU-institutions proxy (`D74PAY + D76PAY` = 21.022) recovers only half of
  Danish `transfer_to_row` (42.660) — Danish RoW transfers include D62
  benefits paid abroad and non-EU D7. All four *sums* are exact. An EU
  rebuild needs `nasa_10_nf_tr` S2 counterpart data or fixed-share splits.
- **EU-paid CAP subsidies** (`subs_other_production_eu`, 7.035 →
  `vtCAP_prodsubsidy`): no delivered value anywhere in `gov_10a_*` — the
  flow sits in sector S212 and `D3REC_S212` carries no observation for DK
  or SE. Candidates: `nasa_10_nf_tr` D39 received by resident sectors net
  of gov `D39PAY`, or CAP budget data.
- Minor: Danish `trans_esa` label "D22+D99" on the capital-transfer rows is
  a typo for D92+D99 (values behave exactly as D9); Eurostat bundles P52
  with valuables as `P52_P53` (both 0.000 for DK 2020).

### EU-27 coverage and Sweden

14/27 countries publish every item the pilot mapping needs for 2020. The
gaps are narrow: `D8` missing for 8 countries and `D39REC` for 5 (both
plausibly zero-and-unpublished — Eurostat drops zero cells; neither is a
row of the Danish file, they only enter the TE identity), `D91`/`D91REC`
missing for EE and SE (Sweden abolished inheritance/capital taxes —
likely a true zero), `D212` missing in taxag S13 for FI/HU/NL. The
counterpart items are patchy EU-wide (`D3REC_S212` in 14/27,
`D9PAY_S2` in 18/27), consistent with the split gap above. TE series run
1995–2025 for all 27 (Finland from 1975). Sweden's full 2020 slice misses
only `D91REC` (true-zero candidate) and `D3REC_S212` (the CAP gap).

### Verdict

**OK confirmed, upgraded to number-exact.** `gov_10a_main` + `gov_10a_taxag`
reproduce the Danish file to the third decimal for every mappable row
(except D41REC +0.62%). What is left is structural, small and enumerable:
the four dom/RoW splits, the D421/D422/D45 detail, PAL as a separate series,
and the EU-paid CAP subsidy row. Each has a named candidate source
(`nasa_10_nf_tr`) or an explicit fallback (fixed shares from a base year).

## Pilot results — `nasa_10_f_bs` / `nasa_10_nf_tr` vs `institutional_financial_accounts.xlsx` (2026-08-18)

Fourth pilot of the parameterization phase. Artifacts:
`data/preprocessing/scripts/download_financial_accounts_dk_2020.py`,
`reconcile_financial_accounts_dk_2020.py`; raw JSON-stat deliveries with
manifest and README under
`data/preprocessing/data/financial_accounts_raw/DK/2020/` (DK + SE pulls of
`nasa_10_f_bs` stocks — both units, both consolidations, incl. the
S128/S129 insurance/pension subsectors — and `nasa_10_nf_tr` flows; EU-27
coverage probes for both; two year probes); 11-sheet workbook
`data/preprocessing/data/financial_accounts_dk2020_reconciliation.xlsx`
(21/23 internal checks pass; the 2 fails are one explained Eurostat
source-data quirk, see below). Instrument definitions were cross-checked
against the colleague's reference modules
`data/read_eurostat_data/financial_accounts_balance_data.py` / `_flow_data.py`.

### What the model actually consumes (inspected, not assumed)

The headline finding precedes any number: **the model never reads this
Excel.** `read_data.py:406-424` and `:556-570` build eight GDX symbols from
it (five `[sector, as_li_net, t]` parameters plus three government-interest
scalars), all exported to the country GDX — and none is ever `$load`-ed.
`data_from_GR.gms:138-140` loads `sector`, `vNetFinAssets` and
`vNetDebtInstruments` from
`Modules/financial_accounts/financial_accounts_data.gdx`, the live Eurostat
`nasa_10_f_bs` pull (PR #107), and the flow variables are model equations
(`model/modules/financial_accounts.gms:107-110`, generated from calibrated
rates `rInterests_s`/`rDividends`/`rRevaluations_s`). So the EU replacement
is already in production, previously unverified; this pilot verifies it.
Incidentally, `read_data.py:562-568` contains three no-op `.rename()` calls
(including an `as`-for-`li` typo) on exactly these orphaned symbols.

### Denmark 2020 reconciliation — exact where unadjusted, and the pension move quantified

The Danish file (20 rows: 5 vars × 4 sectors × as/li/net, bn DKK, 2020,
internally exact to 1e-13) differs from raw Eurostat **only** by the
documented Danish pension-asset reallocation (metadata `sectors`:
households' pension assets moved from financial corporations to
households), which touches `corp` and `hh` but not `gov`/`row`:

- **Equity = F5, exactly.** `vNetEquity` net matches `nasa_10_f_bs` F5 net
  to rounding for the unadjusted sectors (gov +0.007, row −0.020 bn DKK) —
  and row matches in gross as/li too (3,076.8 / 4,080.2). The implied
  corp→hh equity move is mirror-exact from both sides: 2,703.848 (hh) vs
  2,703.841 (corp).
- **The colleague reference definition does not reproduce the Danish
  file.** `data/read_eurostat_data` uses Equity = F51 with F52 counted as
  debt; that misses gov equity by −46.8 and row by +367.0 bn DKK. The live
  module's Equity = F5 / debt = F1+F2+F3+F4+F6+F7+F8−F11 is the
  Danish-consistent one. (Net positions are consolidation-invariant;
  Danish gross levels sit closest to non-consolidated.)
- **Flows are `nasa_10_nf_tr` D41/D42, exactly.** `vNetInterests` and
  `vNetDividends` match gov and row exactly in as (=RECV), li (=PAID) and
  net — gov interest 14.337/12.058/2.279 ties to the government pilot's
  D41REC/D41PAY to the third decimal. corp and hh match exactly in sum;
  the implied moves are interest 51.064 (mirror-exact) and dividends
  22.406/22.407 bn DKK.
- **The pension move is the insurance/pension subsector's portfolio.** The
  total implied moved portfolio (equity move + debt move + removal of the
  4,158.9 bn hh F6 claims) is 5,002.2 bn DKK vs the S128_S129 subsector's
  entire financial-asset portfolio of 4,952.1 bn — within 1%. It is **not
  net-neutral**: Danish hh net financial assets end +837.3 bn DKK above raw
  Eurostat (the moved portfolio exceeds the removed F6 claims). Exact
  composition replication would need the Danish computation, but S128_S129
  balance sheets are published EU-wide, so a close approximation is
  buildable. `nasa_10_nf_tr` publishes no D41/D42 for S128_S129 (DK), so
  the flow-side move cannot be replicated from that dataset.
- **Small unexplained debt-stock gaps** on the unadjusted sectors: gov
  +23.551 and row +46.788 bn DKK (0.3–1.3% of net positions; likeliest
  vintage — the Excel predates the current Eurostat vintage and financial
  accounts revise heavily; equity happens to be revision-stable).
- **`vNetRevaluations` has no source** in either pilot dataset (route if
  ever needed: Δ`nasa_10_f_bs` stocks − `nasa_10_f_tr` transactions −
  other volume changes). The model generates revaluations, so nothing is
  blocked.
- **One Eurostat source-data quirk:** the DK delivery contains a household
  F2 (currency/deposits) *liability* of exactly 5.950 bn that Eurostat's
  own published F total excludes — the two failing workbook checks are this
  additivity gap, present for S14+S15 and S14_S15 alike.

### Government-pilot leftovers probed in `nasa_10_nf_tr`

Of the four gaps the government pilot left open: **rent closed exactly**
(S13 D45 RECV = 0.533); **the D42 dividend bundle closed at D42 level**
(S13 D42 RECV = 5.755 = Danish dividends + quasi-corp; the D421/D422 split
is still undelivered for DK — and IE — though the codes exist); **EU-paid
CAP subsidies found a close candidate** (S2 D39 PAID = 6.809 vs Danish
7.035, −3.2%; the EU is not separable from other RoW in `nasa_10_nf_tr`);
**dom/RoW counterpart splits only bounded** (S2 D62+D7 RECV = 60.837
economy-wide vs Danish gov-specific 42.660 — no payer × receiver
dimension, so a gov split still needs fixed shares or national data).
**PAL is impossible here too**: `nasa_10_nf_tr` has no D51 subitems.

### EU-27 coverage and Sweden

**All 27 member states are complete** for the core 2020 requirement (F,
F2–F8 stocks for S11/S12/S13/S2 plus households, and D41/D42 flows) — the
second pilot with zero EU-27 coverage gaps, after the emissions bridge.
Every country publishes the S14/S15 split *and* the S128_S129 subsector
needed to replicate the pension reallocation. F1/F11 (monetary gold/SDRs)
are absent for most non-financial sectors as true zeros, deliberately not
counted as gaps. Stock series run 1995–2025 for nearly all (HU from 1990,
IE from 2001); flow series 1995–2024/25 (SE from 1993, BG ends 2022).

### Verdict

**OK confirmed — and the row is really "already in production, now
verified".** The two load-bearing symbols (`vNetFinAssets`,
`vNetDebtInstruments`) come from the live module today; this pilot proves
the module's instrument definitions are the Danish-consistent ones and
quantifies the one concept it omits: the Danish pension-asset reallocation
(equity 2,703.8 bn DKK, household net wealth +837.3 bn — now decision 18
in the mapping doc). Remaining defects are enumerable: no pension
reallocation, `geo`/years hardcoded to DK/2019–2020, no raw provenance,
and the D421/D422 and PAL details stay open on the government side.

## Pilot results — `nama_10_nfa_st` / `nama_10_a64_p5` vs `fixed_assets.xlsx` (2026-08-18)

Fifth pilot of the parameterization phase (Pilot 10 overall). Artifacts:
`data/preprocessing/scripts/download_fixed_assets_dk_2020.py`,
`reconcile_fixed_assets_dk_2020.py`; raw JSON-stat deliveries with
manifest and README under
`data/preprocessing/data/fixed_assets_raw/DK/2020/` (DK + SE pulls of
stocks and GFCF; EU-27 coverage and year probes for both);
14-sheet workbook
`data/preprocessing/data/fixed_assets_dk2020_reconciliation.xlsx`
(20/21 identity checks PASS; the one FAIL is the expected gross-vs-net
contrast). Asset map cross-checked against
`data/read_eurostat_data/factor_demand_data.py` and rejected (see below).

### What the model actually consumes

`read_data.py:89` maps the Danish file's 7 ESA-style asset codes onto
GREU `k ∈ {iB, iT, iM}` and `:362-370` sums to that 3-type stock.
`data_from_GR.gms:126` `$load`s `qK`; `:592-594` copies it into
`qProd[iM/iT/iB]` and `:601` freezes `qK_k_i` at the 2020 cross-section.
Unlike `institutional_financial_accounts.xlsx`, **this Excel is
load-bearing**. `qI_k_i` does *not* come from this file — it comes from
`io_invest_long_format.xlsx` (supplying dimension dropped). The GFCF
comparison below is gap-3 use-margin groundwork, not a second input
pilot.

### Denmark 2020 stocks — net current replacement cost, number-exact

The Danish file (296 rows, 57 industries, 7 assets, bn DKK, 2020 only,
total **7,624.010**) is net capital stock at current replacement cost:

| GREU `k` | Danish | Eurostat net `CRC_MNAC` | Diff |
|---|---:|---:|---:|
| total | 7,624.010 | `N11N` 7,624.016 | +0.006 |
| `iB` | 6,038.713 | `N11KN` 6,038.712 | −0.000 |
| `iT` | 397.388 | `N1131N` 397.392 | +0.004 |
| `iM` | 1,187.909 | `N1132N+N11ON+N115N+N117N` 1,187.912 | +0.003 |

The 7-type list also matches once Eurostat's unsplit `N112N` is compared
to Danish `N1121+N1122_3` (both 2,521.376; both map to `iB`, so the
missing buildings-vs-structures split is irrelevant for `qK`). Gross
`N11G` is 13,881.699 — ~1.82×, the wrong concept. In 2020,
`CLV20_MNAC` equals `CRC_MNAC` (chain-linked base year). All dwellings
sit in NACE L (`L N111N` = `TOTAL N111N` = 3,517.338); `L68A` (owner-occupied
imputed rents, 2,095.455) is of-which L and must not be added.

**24 of 28 industry clusters match to rounding (<0.02%).** The four that
do not are the known NACE-L / services boundary (decision 7) and
**cancel**:

| Cluster (GREU) | DK | Eurostat | Diff | % |
|---|---:|---:|---:|---:|
| L (`68203`) | 3,526.122 | 3,797.713 | +271.591 | +7.70% |
| business services (`71000`) | 523.077 | 261.606 | −261.471 | −50.0% |
| public `off` | 1,067.924 | 1,059.543 | −8.381 | −0.79% |
| consumer `55560` | 263.024 | 261.288 | −1.736 | −0.66% |
| four-cluster sum | | | −0.0 | |

### Gap-3 use margin — GFCF 3-type totals also number-exact

Danish `io_invest_long_format.xlsx` 2020 (the object's `qI_k_i` actually
uses) vs `nama_10_a64_p5` P51G `CP_MNAC`:

| GREU `k` | Danish invest | Eurostat GFCF | Diff |
|---|---:|---:|---:|
| total | 516.141 | `N11G` 516.141 | +0.000 |
| `iB` | 254.935 | `N11KG` 254.935 | 0 |
| `iT` | 36.177 | `N1131G` 36.177 | 0 |
| `iM` | 225.029 | `N11G−N11KG−N1131G` 225.030 | +0.000 |

The same four clusters reappear on the flow side (L +14.070 vs 71000
−13.558, with `off`/`55560` absorbing the rest). Gap-3's use-margin
*national 3-type totals* are direct data for Denmark, not an A21
estimation problem.

### A21 → GREU lookup (the gap-3 "do this first")

GREU industries do **not** partition into A21 sections. Three span
several: `55560` → I,J,N,R,S,T; `71000` → J,M,N; `off` → O,P,Q,R.
Wholly-contained `n_g`: A=13, C=13, H=12, E=7, G=3, D=2, B=F=K=L=1;
I,J,M,N,O,P,Q,R,S,T = 0. The identification arithmetic (years required
≈ `n_g`) is therefore not a partition; manufacturing (C, 13) still will
not identify from time variation alone.

### EU-27 coverage and Sweden

**All 27 member states publish 2020 net stocks including transport
(`N11N` + `N1131N`)** at national total. Industry detail is A64 for 9/27
and A21 for the rest, except Malta which is missing A21 sections B
(mining) and D (electricity). No PIM estimation is needed.
Stocks at A64: 9/27 (AT, BG, CZ, DK, EL, FI, LV, SE, SK). GFCF at A64 ×
the three GREU types: **13/27** (the 2026-08-17 in-memory probe,
confirmed against saved payloads): AT, BG, CY, CZ, DK, EL, FI, HU, LV,
PT, RO, SE, SK. CY/HU/PT/RO have A64 GFCF but only A21 stocks. Sweden
2020: net stock 16,158.322 bn SEK, `iT` 536.15, GFCF 1,229.784, A64 on
both, **gross stocks not published**. Year span typically 1995–2024
(DK stocks/GFCF 1975–2025; SE 1993–2023/24).

### Colleague reference — dataset codes yes, asset map no

`data/read_eurostat_data/factor_demand_data.py` pulls `nama_10_nfa_st`
in `CRC_MEUR` **gross** (`N11KG`/`N11MG`/`N115G`/`N117G`) and has no
`iT` (`N11MG` includes transport). That would scale Danish `qK` ~1.82×
and drop 397.4 bn DKK of transport stock (5.2% of the total, 33% of
machinery+transport). It also fails for Sweden, which publishes net
only. Keep the dataset codes; do not copy the asset map.

### Verdict

**OK confirmed.** The concept the model uses (net CRC, three GREU types)
is published EU-wide and matches Denmark to rounding. Remaining defects
are enumerable and already on the backlog: decision 7 (four clusters),
A64 vs A21 industry detail for a minority of countries (9/27 stocks,
13/27 GFCF), and the three spanning GREU industries for any A21
estimator. The mapping-table "A21 only / may need PIM" claim is
withdrawn.

## Pilot results — `env_ac_ainah_r2` / `env_air_gge` vs `non_energy_emissions.xlsx` (2026-08-19)

Sixth pilot of the parameterization phase (Pilot 11 overall). Artifacts:
`data/preprocessing/scripts/download_non_energy_emissions_dk_2020.py`,
`reconcile_non_energy_emissions_dk_2020.py`; raw JSON-stat deliveries with
manifest and README under
`data/preprocessing/data/non_energy_emissions_raw/DK/2020/` (DK + SE
ainah and CRF1/2/3/5; EU-27 coverage and year probes); 12-sheet workbook
`data/preprocessing/data/non_energy_emissions_dk2020_reconciliation.xlsx`
(13/17 identity checks PASS; the four FAIL are the expected item-9
CH4/N2O combined and split-identity gaps). The 2026-07-30 PEFA-pilot
ainah pull is preserved for vintage comparison and is **number-identical**
on every TOTAL_HH gas.

### What the model actually consumes

`read_data.py:103-116` stacks the gas columns, maps `flow` via
`dict_transaction` (`cons_inter` → `input_in_production`, `cons_hh` →
`household_consumption`) and `co2_xbio`/`co2_eq` via `dict_ebalitems`,
and exports `NonEnergyEmissions[ebalitems,transaction,d,t]`.
`data_from_GR.gms:128` `$load`s it; `:572` sets `qEmmxE[em,d,t]`. That
parameter is used in `model/modules/emissions.gms` and the non-energy CO2
tax in `energy_and_emissions_taxes.gms`. Dummy zeros would silently drop
process-emission tax and non-energy GHGs. **This Excel is load-bearing.**

Danish file: sheet `ems_non_energy`, 58 rows, 2020 only, `bal=use`, flows
`cons_inter` (57 GREU industries) + `cons_hh` (`cHou`). Gases `ch4`,
`co2_bio` (all empty), `co2_xbio`, `n2o`, `hfc`, `pfc`, `sf6`, `co2_eq`.
F-gases already in CO2e (`GWP=1` in the model). AR5 identity
`co2_eq = co2_xbio + 28·CH4 + 265·N2O + F-gases` holds to 1e-12.
Energy file has no F-gas columns; combined air-account total = energy +
non-energy.

### National split — F-gases exact; CH4/N2O identity is tautological

Recomputed combined boundary matches the PEFA-pilot figures. The new
test is `implied non-energy = ainah TOTAL_HH − GREU energy` vs the
Danish non-energy file:

| Pollutant | GREU energy | GREU non-energy | Combined | ainah TOTAL_HH | Combined − ainah | Implied NE − GREU NE |
|---|---:|---:|---:|---:|---:|---:|
| CH4 kt | 10.395 | 298.010 | 308.405 | 334.834 | −26.430 | +26.430 |
| N2O kt | 1.987 | 18.050 | 20.036 | 20.672 | −0.636 | +0.636 |
| fossil CO2 kt | 65,098.224 | 1,929.779 | 67,028.003 | 67,023.396 | +4.607 | −4.607 |
| biogenic CO2 kt | 17,036.703 | 0 | 17,036.703 | 17,036.781 | −0.078 | +0.078 |
| F-gases kt CO2e | 0 | 364.426 | 364.426 | 364.427 | −0.001 | +0.001 |
| GHG kt CO2e | 65,915.713 | 15,421.669 | 81,337.382 | 82,241.335 | −903.953 | +903.953 |

F-gases pass (energy share is zero; 100% process). Fossil CO2 identity
passes at the 5 kt tolerance — the residual *is* the combined-boundary
CO2 gap, redistributed. CH4 and N2O fail by construction: subtracting
energy just parks the known combined residual on the non-energy side.
That is not a derivation.

Ainah `CH4_CO2E/CH4 = 28` and `N2O_CO2E/N2O = 265` (AR5). Ainah TOTAL_HH
is unchanged vs the 2026-07-30 pull on every gas — item 9 is not an
Eurostat revision since the PEFA pilot.

### Item 9 — two stacked A01 gaps, not a missing source

99% of the national CH4 gap sits in the A01 agriculture cluster
(+26.148 kt of +26.430); waste `E37-E39` is +0.714 kt.

| Comparison | Left | Right | Diff |
|---|---:|---:|---:|
| GREU A01 non-energy CH4 vs CRF3 CH4 | 260.529 | 277.970 | +17.441 |
| ainah A01 CH4 vs CRF3 CH4 | 287.399 | 277.970 | +9.429 |
| ainah A01 CH4 vs GREU A01 combined CH4 | 287.399 | 261.252 | +26.148 |
| CRF2+3+5 GHG vs GREU non-energy CO2e | 15,610.410 | 15,421.669 | +188.741 |
| CRF2F HFC_CO2E vs GREU HFC | 316.520 | 316.520 | 0.000 |
| CRF1 GHG vs GREU energy CO2e | 27,303.450 | 65,915.713 | −38,612 |
| ainah GHG TOTAL_HH vs TOTX4_MEMO | 82,241.335 | 43,237.230 | −39,004 |

CRF1 vs GREU energy is the known ~39 Mt bunker/residence wedge — **do
not subtract CRF1 from ainah**. CRF2F HFC matches GREU HFC exactly.
CRF2+3+5 vs GREU non-energy GHG is +1.22% (usable national process
control). N2O is the same agriculture story at smaller scale (CRF3 N2O
18.050 vs GREU A01 17.355).

Public EU data cannot tell a GREU national adjustment from an older
inventory vintage baked into the Danish file. There is no missing
dataset. For an EU package, take ainah by industry minus energy (higher
A01 CH4, residence-consistent with the energy file); do not try to
reproduce the Danish agriculture undercount.

### Household and the CO2 allocation

Household F-gases and CH4 are close (identity +1.42 and +0.05 kt).
Household fossil CO2 is not: combined HH is ~73 kt above ainah HH even
though the *national* fossil-CO2 total matches to +4.6 kt. The
non-energy household CO2 row (65 kt) is not recoverable as
`ainah_HH − GREU energy_HH`. Keep F-gas and CH4 household rows; do not
trust the CO2 household residual identity.

### EU-27 coverage and Sweden

**All 27 member states** publish 2020 ainah at full A64 (64/64 leaves)
for GHG, CO2, CH4, N2O and HFC, and **all 27** publish CRF1/2/3/5.
Year span on ainah TOTAL_HH GHG is typically 18 years (2008–2025);
DE/HR have 20 (2006–2025); DK/HU/MT/NL/PT/SK have 31. Coverage is not
the blocker.

Sweden 2020 (no GREU non-energy file to check): ainah GHG TOTAL_HH
48,660 kt CO2e; F-gases 986.3; CRF1 31,988; CRF2+3+5 13,980; inventory
TOTX4_MEMO 45,969. The residence/territory wedge is ~2.7 Mt (much
smaller than Denmark's shipping bunker wedge). A Sweden package can
copy ainah F-gases as non-energy and use CRF2+3+5 / ainah industry
clusters for process CH4/N2O/CO2.

### EU recipe (and what not to do)

- **F-gases:** copy ainah `HFC_CO2E+PFC_CO2E+NF3_SF6_CO2E` wholly as
  non-energy. Do not substitute CRF2F HFC — that is the HFC component
  only (316.520 of 364.426 kt CO2e) and drops SF6/PFC.
- **Fossil CO2:** `ainah − energy` is usable nationally (4.6 kt /
  0.24% of non-energy). Do not use the household residual identity.
- **CH4/N2O:** use ainah by industry (A01, waste) minus energy, not the
  national residual against the Danish file.
- **Do not** invent a PEFA × emission-factor energy engine for DK —
  GREU energy already closes fossil CO2 to −0.007%.
- **Do not** subtract territorial CRF1 from residence ainah.

### Verdict

**COARSER / PILOT DONE.** The file is load-bearing. Eurostat publishes
the combined air-account control and an independent process-emissions
control, both EU-27-complete at A64. It does not publish GREU's energy /
non-energy split; F-gases and national fossil CO2 can be derived, CH4/N2O
must be taken from ainah industry (or CRF3/5) rather than from
`ainah − energy` against the Danish levels. Item 9 is closed as a
sourcing task.

## Pilot results — `nama_10_co3_p3` vs GREU household consumption groups (2026-08-19)

Seventh pilot of the parameterization phase (Pilot 12 overall). Last
unpiloted Danish input. Artifacts:
`data/preprocessing/scripts/download_hh_consumption_dk_2020.py`,
`reconcile_hh_consumption_dk_2020.py`; raw JSON-stat deliveries with
manifest and README under
`data/preprocessing/data/hh_consumption_raw/DK/2020/` (DK + SE 2020;
EU-27 coverage and year probes); workbook
`data/preprocessing/data/hh_consumption_dk2020_reconciliation.xlsx`.
Live JSON-stat dimensions are `freq, unit, coicop, geo, time` — **no
`na_item`** (the table is already household FCE). National total code is
`TOTAL`, not `CP00`. Finest published digit is 3 (`CP011`, `CP045`, …).

### What the model actually consumes

There is no separate household-consumption Excel. The 12 GREU `c` groups
are the `d` columns of `io_long_format.xlsx` under `col_l1` in
`{cons_hh, cons_hh_foreign}`. `read_data.py:220-238` adds those two
columns (the model has no tourist split) and exports `vIO_y` / `vIO_m`.
`data_from_GR.gms:125` `$load`s them; `:414-517` builds purchaser `vD[d,t]`
/ `qD[d,t]` (prod+imp + distributed `TaxSub`+`Moms`). Household
`prim_input` is only `tax_products`+`tax_vat`, so the all-rows column
total is the CES quantity. `input_output.gms:141` `vC[t] = sum(c, vD[c,t])`.
`consumption_disaggregated.gms:87` calibrates `qCHh` / `uCHh` from
`qD[c,t1]`. Dummy equal shares would silently mis-calibrate
food/housing/cars/tourism. **The 12-group split is load-bearing.**

Energy groups `cHouEne` / `cCarEne` are also filled from the energy IO
(Sweden public core already constructs them from PEFA `HH_HEAT`/`HH_OTH`
and `HH_TRA`). This pilot does not invent a PEFA×price household energy
engine and does not rebuild industry × group cells (FIGARO already
matched the total).

### Totals — FIGARO identity holds; COICOP is S14 only

Recomputed from `figaro_raw/`, not pasted from Pilot 1. Units bn DKK.

| Comparison | Left | Right | Diff | Result |
|---|---:|---:|---:|---|
| IO `cons_hh` vs FIGARO P3_S14+P3_S15+OP_RES+OP_NRES | 1,089.667 | 1,089.668 | +0.001 | PASS |
| IO `cons_hh_foreign` vs abs(FIGARO OP_NRES) | 27.747 | 27.747 | −0.000 | PASS |
| `nama_10_co3_p3` TOTAL vs FIGARO P3_S14 | 1,044.357 | 1,066.568 | +22.211 | PASS (≤5%) |
| TOTAL vs IO `cons_hh` (S14 vs S14+S15+tourism) | 1,044.357 | 1,089.667 | +45.310 | FAIL expected |
| TOTAL vs CES `vD` (`cons_hh`+`cons_hh_foreign`) | 1,044.357 | 1,117.414 | +73.056 | FAIL expected |

COICOP is purchaser prices, households only. Danish `cons_hh` includes
NPISH (`P3_S15` ≈ 33.7) and tourism (`OP_RES` +17.159, `OP_NRES` −27.747);
FIGARO `P3_S14` 1,066.568 vs COICOP 1,044.357 is the remaining valuation
wedge. `read_data.py` then *adds* the foreign column, so CES calibrates
on 1,117.414. Compare **shares** as well as levels.

### 3-digit spanning — 3 of 12 uniquely identified

`cons_hh_coicop_map` is 299 lines of 5-digit-style ECOICOP stored as
floats (`1111.0` = cereals); padded to 5 digits and collapsed to `CP0xx`.
The only NA coicop is `cTou`. The map is **COICOP 2018-style** (tobacco
= 02.3, alcohol production services = 02.2); `nama_10_co3_p3` is
**COICOP 1999** (tobacco = `CP022`, narcotics = `CP023` empty). Ten map
3-digit codes are absent from the 1999 dimension (`CP013`, `CP024`,
`CP064`, `CP074`, `CP097`, `CP098`, `CP131`–`CP139`).

Six published 1999 3-digit parents span more than one GREU group:
`CP011` (four food groups), `CP031`/`CP032`/`CP056` (`cNonFood`+`cSer`),
`CP044` (`cHou`+`cSer`), `CP072` (`cCarEne`+`cSer`). `cSer` therefore
connects housing, non-food and car energy into one 3-digit component —
those groups cannot be uniquely identified without 4-digit COICOP.

Uniquely identified at published 3-digit: `cCar` (`CP071`), `cHouEne`
(`CP045`), `cFoodBev` (`CP012`+`CP021` only — tobacco missing).

| GREU | CES `vD` | Eurostat | Identification | Result |
|---|---:|---:|---|---|
| `cCar` | 50.978 | `CP071` 48.092 | unique | PASS (−5.7%; share 4.56% vs 4.60%) |
| `cHouEne` | 51.868 | `CP045` 48.102 | unique | PASS (−7.3%; share 4.64% vs 4.61%) |
| `cFoodBev` | 54.239 | `CP012`+`CP021` 34.715 | unique, incomplete | FAIL (2018 tobacco=023 vs 1999 `CP022`) |
| `cFoodBev` vs 1999 bev+tobacco | 54.239 | `CP012`+`CP021`+`CP022` 50.847 | remap | PASS (−6.3%) |
| FOOD_CP011 (veg+meat+fish+dairy) | 114.289 | `CP011` 112.036 | cluster | PASS (−2.0%) |
| `cTou` | 17.159 | no COICOP; FIGARO `OP_RES` 17.159 | unmapped | PASS vs `OP_RES` |

`cCarEne` 22.035 vs mixed `CP072` 60.886 (fuels + spare parts +
maintenance in `cSer`) — expected FAIL. `cHou` vs exclusive
`CP041`+`CP042`+`CP043` 258.976 vs 230.904 FAIL (`CP044` water/dwelling
services spans `cSer`).

### Energy groups and `cTou`

- `cHouEne` vs `CP045`: usable 3-digit control; Sweden public core
  already fills this from PEFA household heat/appliances, which remains
  the EU recipe.
- `cCarEne` cannot be isolated at 3-digit. Use PEFA `HH_TRA`.
- `cTou` (“expenses in other countries”) has no COICOP row.
  `nama_10_co3_p3` is domestic household FCE. FIGARO `OP_RES` matches
  17.159 bn DKK exactly — treat `cTou` as a tourism/RoW residual.

### EU-27 coverage and Sweden

All 27 member states publish 2020 `CP_MNAC` TOTAL and 3-digit COICOP
(43–47 of the 47 possible 3-digit codes; DE/FI/NL/PL at 43). Year probe
`TOTAL`/`CP_MNAC`: every country has 2020; span 1975–2024 (28–48 years).
Sweden 2020 TOTAL 2,147.511 bn SEK, 12 two-digit / 47 three-digit codes
(DK publishes 44 of the same 47; same digit depth). `CP045` 106.848,
`CP071` 75.688, `CP072` 130.946.

### Recipe

1. Collapse `cons_hh_coicop_map` to the digit depth the country publishes
   (3-digit everywhere in 2020; remap 2018 02.3 tobacco → 1999 `CP022`).
2. Take uniquely identified groups and the food cluster from that
   aggregation; allocate spanning 3-digit parents (`CP044`, `CP031`,
   `CP072`, …) with a documented key or leave them in `cSer`/`cNonFood`
   as the map’s 5-digit split would have.
3. Fill `cHouEne` / `cCarEne` from the energy core (PEFA household uses),
   not from `CP045`/`CP072`.
4. Set `cTou` from FIGARO `OP_RES` (or a national-accounts residents-abroad
   residual), not from domestic COICOP.
5. Do **not** rebuild the industry × consumption-group matrix; cells stay
   FIGARO/SUT. Scale the purpose split to the FIGARO household total.

### Verdict

**COARSER / PILOT DONE.** The 12-group split is load-bearing. Eurostat
publishes household FCE by 3-digit COICOP for all 27 countries, which is
enough to identify cars, household energy, the food cluster and
(after a 1999 tobacco remap) beverages+tobacco. It cannot uniquely
identify services/non-food/housing/car-energy at 3-digit because those
groups share parents, and it does not contain tourism abroad. That is a
digit-depth and concept limit, not a missing source.

## Julia energy module — `env_ac_pefasu` as build source (2026-08-27)

Pilot 2 asked whether PEFA can *reproduce* GREU's physical energy. It can
(−0.611%). This entry asks a different question: what does PEFA look like as
the **source a year-generic Julia energy account is built from**, for any EU-27
country rather than for Denmark. All figures below are from the preserved
`env_ac_pefasu_DK_2020.json` pull unless stated.

### The industry grain already matches the Julia model

PEFA publishes the 21 clean NACE sections `A`–`U` alongside its subsections.
The Julia translation's input-output layer works at exactly that grain
(`InputOutputSettings.section_to_industry`, labels `iA`…`iU`). **No concordance
is needed between PEFA and the Julia industry set** — unlike the A64/A21 work
that gap 3 required. This is the single largest structural advantage the
energy account has over the other EU inputs.

Match on a **positive list of the 21 sections**, not by filtering unwanted codes
out. PEFA also carries `TOTAL`, `HH`, `ENV`, `ROW_ACT`, `SD_SU`, `NRG_FLOW`,
`CH_INV_PA`, `G-U_X_H` and every NACE subsection; Eurostat adds codes over time,
and a negative list would let new ones into the account unnoticed.

### Household purpose is observed; industry purpose is not

`HH_HEAT`, `HH_TRA` and `HH_OTH` map directly onto GREU `heating`, `transport`
and `appliances`. Industry rows carry no purpose dimension at all. This is the
same split Pilot 2 recorded from the reconciliation side, restated here as a
build fact: three of GREU's six `purp` values arrive observed, and only for
households.

### Product codes are one continuous sequence

The classification numbers run 01–31 once across all three groups, with the
letter as a redundant group label and `00` reserved per letter for the group
aggregate:

| Group | Codes | Count |
|---|---|---:|
| Natural inputs | `N01`–`N07` | 7 |
| Energy products | `P08`–`P27` | 20 |
| Residuals | `R28`–`R31` | 4 |

So the three groups partition the classification exactly, with no gaps and no
overlap. Aggregates and memo items to keep out of the cells: `N00`, `P00`,
`R00`, `N00_P00_R00`, `EPRD_OUSE`, `SD_IO`.

### The build invariant: supply = use **per activity**

PEFA is a physical flow account, so every resident activity conserves energy —
what it takes in it must put out. Measured across all 21 sections and the three
household activities for DK 2020, the largest absolute imbalance is **0.3 TJ**.

This does **not** hold product by product: transformation moves energy between
products and trade breaks the product balance. `P19` residual fuel oil alone
supplies 55,345 TJ against 486,626 TJ of use.

A tolerance on this check must be **relative to the activity's own throughput
with an absolute floor**, not absolute. Denmark is ~2,111 PJ, Germany ~13,000,
Malta ~30; and sections `T` and `U` are zero for Denmark, so a purely relative
tolerance divides by zero.

### Absence is not zero — and this has already cost this project once

For DK 2020 every one of the 31 product codes is present in the response; five
are reported as explicit zeros (`N02`, `N07`, `P08`, `P16`, `P22` — no nuclear,
no naphtha, no hard coal). For another country a code may be **unpublished**, in
which case it does not appear in the fetched table at all.

The Sweden monetary builder made exactly this mistake, silently zeroing
916.7847 PJ of Swedish coal and crude (see the 2026-07-31 defect record above).
Two consequences for the Julia build:

1. Fetch **without** filtering the product dimension server-side. Filtering to
   the expected codes makes an unpublished code indistinguishable from a zero.
2. Assert that the returned code set covers the expected products, and fail
   naming the missing code.

`SD_IO` is zero for DK 2020 but exists precisely because it is not zero
everywhere. A non-zero value must be a stated policy — hard error or explicit
carried residual — not an accident.

### Open anomaly — Denmark files hard coal under brown coal

**Resolved 2026-09-28:** `nrg_bal_c` books all of Denmark's coal as `C0129`
other bituminous coal, with lignite and peat at zero. So the content of `P09`
is hard coal under a brown-coal label. The numbers are in the country register,
under DK. The text below is the original note.

`P08` (hard coal) is **zero** for DK 2020 while `P09` (brown coal and peat)
carries 33,175.8 TJ. Denmark has no brown coal or peat resources;
`energy_and_emissions.xlsx` reports 41.4 PJ of `coal` in intermediate use. This
looks like a classification choice in the Danish PEFA submission and is
**unresolved**.

It is also the class of error no arithmetic invariant catches: the activity
balance closes either way. The automatable substitute is cross-source
reconciliation against `nrg_bal_c` per product group, run once for all 27
countries — not a per-country inspection.

### Year coverage

`env_ac_pefasu` covers **DK 2000–2024** (live API check, 2026-08-27), so the EU
side imposes no year constraint. The binding constraint is Danish and runs the
other way: see the energy-file year note in
`data/preprocessing/data/energy_data_notes.md`.

## Implicit energy prices — DK 2020 kr./GJ and the price cross-check (2026-08-27)

Pilot 5 established that **no** public source jointly identifies the monetary
energy cells. This entry quantifies the same conclusion from the price side, and
records two traps in Eurostat's price components.

Method: implicit unit values from `energy_and_emissions.xlsx`, `bal = use`,
2020. Because `purch` is in bn DKK and `pj` in petajoules, 1 bn DKK/PJ is
exactly 1,000 kr./GJ — the unit the GAMS model already uses for `pEpj`.

### Headline

| Aggregate | PJ | Purchaser value | kr./GJ |
|---|---:|---:|---:|
| Intermediate use (`cons_inter`) | 1,535.6 | 111.16 bn | **72.4** |
| Households (`cons_hh`) | 253.7 | 73.61 bn | **290.2** |

The 4× gap is tax and VAT, not physics: households pay 21.57 bn in the five
product taxes and 14.57 bn in VAT, against 11.29 bn and 2.65 bn for industry.

**179.9 PJ of use carries no monetary value at all** — wind/solar/hydro (66.42),
waste (41.59), ambient heat (13.14), wood waste, straw, and the district-heat
and electricity transmission losses. These rows have no basic price anywhere.

Three independent sanity checks confirm the calculation: household electricity
615.0 kr./GJ = 2.21 kr./kWh; petrol 312.4 kr./GJ at 32.0 MJ/l = 10.00 kr./l;
diesel 245.9 kr./GJ at 35.9 MJ/l = 8.83 kr./l. All three are the known Danish
2020 levels.

### Totals are reproducible; the component split is not

Against Eurostat published prices, all-band annual averages, national currency,
inclusive of every tax:

| Product | User | GREU | Eurostat | Diff | Source |
|---|---|---:|---:|---:|---|
| Diesel | Households | 245.9 | 252.3 | +2.6% | Weekly Oil Bulletin |
| Electricity | Industry | 231.6 | 250.2 | +8.0% | `nrg_pc_205` |
| Petrol | Households | 312.4 | 337.6 | +8.1% | Weekly Oil Bulletin |
| Electricity | Households | 615.0 | 507.7 | −17.4% | `nrg_pc_204` |
| Natural gas | Households | 190.9 | 155.4 | −18.6% | `nrg_pc_202` |
| Natural gas | Industry | 107.8 | 85.6 | −20.6% | `nrg_pc_203` |

Transport fuels land within 8%; grid-bound energy is 8–21% off. That is
coherent: for petrol and diesel the pump price *is* the unit value, while
electricity and gas tariffs with fixed charges and consumption bands are a
different object from a national-accounts unit value.

Broken into components the agreement disappears — and the components are what
the model needs, because `tpE` (ad valorem) and `tqE` (per unit) are separate
instruments and a CO2 tax works through the second:

| Component, kr./GJ | El: GREU | El: Eurostat | Gas: GREU | Gas: Eurostat |
|---|---:|---:|---:|---:|
| Basic price / energy + network | 268.4 | 192.3 | 92.1 | 59.4 |
| Taxes excluding VAT | 224.3 | 213.9 | 60.8 | 64.9 |
| VAT | 122.3 | 101.6 | 38.0 | 31.1 |
| **Total** | **615.0** | **507.7** | **190.9** | **155.4** |

Both columns are households.

Taxes agree within 7%; the basic price is 28–36% out, in the opposite
direction. The two errors partly cancel in the total. This is Pilot 5's
"0 of 862 rows source-complete" seen from the price side: a reproducible total
is not a usable decomposition.

### Two traps in `nrg_pc_2xx`

**`TAX_FEE_LEV_CHRG` includes VAT.** Verified exactly on both datasets:
`TAX_ENV + TAX_RNW + VAT = TAX_FEE_LEV_CHRG` (household gas: 95.9621 =
95.9621; household electricity: 1.1355 ≈ 1.1356). The all-in price is therefore
`NRG_SUP + NETC + TAX_FEE_LEV_CHRG`. Adding VAT again inflates every price by
roughly a fifth.

**The non-household VAT component cannot be VAT.** In `nrg_pc_205` the VAT
figure is 97.9 kr./GJ on a pre-tax base of 152.3 kr./GJ — 64%. Unresolved; do
not use that field until it is explained.

### Verdict

**No change to the Pilot 5 verdict.** Public price sources reproduce
energy price *totals* to within 8% for transport fuels and 8–21% for grid
energy, and are usable as calibration controls at that level. They do not
supply a defensible basic/tax/VAT decomposition at product × user, which is
what the model consumes. Monetary energy cells stay modelled.

## Branch review — `create_energy_IO_and_energybalance_in_values` (2026-10-26)

Karl Nørgaard's branch on this repo (7 commits, 2026-03-31 to 2026-06-22, last
one "w.i.p"; `ade89c8`). Reviewed from a local clone before it was removed
from the workspace. The branch is on `origin`; nothing here is lost. Read it
for the design questions it hit, not for code or numbers.

### What it is

One thing, 846 lines in 13 files: a GAMS NLP in `data/data_from_GR.gms`
(lines 153–534, behind `%auto_generate_energy_IO%`) that constructs the
energy IO and the energy balance **in money** from the energy balance in PJ
(DST-filerne) and the monetary IO (`vIO_y`, `vIO_m`, `vIO_a`). Two stages:

1. Find a price per energy product per supplier and per user (`pS_y`, `pS_m`,
   `pD_`) and split every IO cell into an energy part and a non-energy part
   (`vIOE__y + vIOxE__y = vIO_y`), minimising a RAS or squared penalty against
   a start guess. Constraint `E_vTradeBalance`: value of supply equals value of
   use **per energy product** across the whole economy. Energy tax and VAT are
   proportional to PJ (`E_taxsub`, `E_moms`).
2. From that, an energy balance in money (`Energybalance_ext`: basic, margin,
   energy tax, VAT, purchaser) with one national purpose vector and a product
   split that starts as `1/card(e)`.

Start prices come from a previous GAMS calibration (`pE_avg` via
`data/get_initial_energy_prices.py`); products with no price get 0.01 bn
DKK/PJ. Helper `check.py` lists the `qEpj` cells that have no `pEpj`.
`data/Modules/energy_accounts/energy_accounts_data.py` is a stub that fetches
`env_ac_pefasu` for DK 2020 to Excel and does nothing else. The rest of the
branch is an older `main` (March 2026) with no energy content of its own.

### Result in the committed `data/data.gdx`

- Stage 2 was never solved: `Energybalance_ext` has 0 records.
- Stage 1 solved (`obj` = 1,007.9) but does not reproduce the Danish energy
  IO. Row sums per supplier, 2020, bn DKK, constructed vs actual: electricity
  `35011` **0 vs 44.81**; refinery `19000` 3 vs 20.40; `35002` 3 vs 10.18;
  oil and gas extraction `0600a` 5.42 vs 8.51; farming `01011` 13.94 vs 0.59;
  wood `16000` 10.02 vs 0.12. Of 22 cells above 0.5 bn, 0 are within 25%.
  His own comment at line 527: "overwrite - does not work as intended".
- Two code defects: `vIO_y[i,'invt_ene',t] = 10-7` (lines 383–384) is 3, not
  1e-7, so every energy inventory cell is 3 bn DKK; and the "naive test"
  (lines 1038–1044) runs after the IO has been regrouped into `energy`, `xEne`,
  `cHouEne` columns (lines 740–786), so it compares cells that no longer sit
  in the same place. `initial_energy_price.gdx`, loaded at line 309, is not in
  the repo, so the branch does not run as committed.

**Verdict: no usable numbers, and nothing for the finished physical energy and
emissions modules.** The Sweden 2020 public core above is the completed
version of what this branch attempted.

### Three points for Julia step 9 (the PJ-to-money link)

1. **He hit the "no money side" problem (plan item 8b.5).** `price_vector0`
   gives 0.01 to Waste, Heat pumps, Renewable energy, Wood waste and Captured
   CO2 because they have no price, against 0.158 bn DKK/PJ for electricity
   and 0.148 for district heat. `check.py` is the list of `qEpj` cells without
   `pEpj`. Look at how the GAMS model carries those cells before choosing the
   form of κ.
2. **His closure is plan item 8b.4.** `E_vTradeBalance` is market clearing per
   energy product in value, with separate supplier and user prices: the same
   closure as the GAMS model's `qEtot[e,t]` (`energy_markets.gms:230`) and the
   plan's proposal for giving supply an equation.
3. **An IO cell is not pure energy.** The split `vIOE__y + vIOxE__y` exists
   because a CPA cell (for example `C19`, which also holds lubricants and
   bitumen, PEFA `R31`) mixes energy and non-energy money. A κ on
   `qPurchaserUse_p_u` absorbs that mix in the coefficient. Fine, but record it
   as an assumption in the Julia register.

## PJ against money at A64 — Julia step 9a, DK 2019 (2026-10-26)

The measurement the Julia plan asks for before the PJ-to-money link is designed.
It cross-tabulates resident energy use `qEUse_e_d` (PEFA, PJ) against
`qPurchaserUse_p_u` (`naio_10_cp1610` at basic prices, million EUR) through a
PEFA-to-CPA map. Script `data/preprocessing/scripts/measure_pj_to_money_dk_2019.py`,
workbook `data/preprocessing/data/pj_to_money_dk2019.xlsx`. It reads the Julia
model's data-step CSVs (not checked in) and fills nothing.

2019 is the base year, so prices are 1 and a money cell is a value; million EUR
per PJ is exactly EUR per GJ. Resident use is 2,407.0 PJ in 757 cells with a
value (786 mask cells). Six maps were measured: the data phase's
(`build_energy_money_public_core.py:49-54`, collapsed to A64, so `CPA_B05` and
`CPA_B06` are both `B`), four one-product changes (`P13→D`, `P23→A02`,
`P25→D`, waste `R28`/`R29` unmapped), and the plan's reading (`P13→D` with
waste unmapped).

### Natural gas belongs in `D`

Under the data phase's map (`P13→B`), 30 industries use natural gas and buy
nothing at all from `B`: trade, offices, transport services, small
manufacturing; 3.6 PJ. The same 29–30 cells fail in every year 2015–2019.
Households' `B` purchases give their 22.9 PJ of gas a price of 1.7 EUR/GJ. With
`P13→D` every cell with an energy product has a money cell, in every year.

### Forecast pruning removes money cells that carry PJ

`InputOutput.jl` removes small purchaser-use cells from the forecast years
(`forecast_indices`): a cell up to 1e-5 of `vY + vM` (7.11 million EUR in 2019)
and up to 1 % of its row and column, within a 5 % loss per row and column.
3,687 product-use cells exist in 2019 and 2,217 survive into 2020. The Python
mirror equals the model's `purchaser_use_p_u_t` cell by cell in both years
(checked by loading the Julia model).

Under the plan's map, **251 cells with 12.2 PJ have a money cell in 2019 and
none from 2020.** Most are oil products: 234 `C19` cells, 7.9 PJ, in 32 service
and light-manufacturing industries. The rest are wood (8 cells, 4.0 PJ, the
largest `iA01` with 2.0 PJ against 0.42 million EUR) and electricity or gas
(9 cells, 0.4 PJ). Under the data phase's map it is 268 cells and 21.0 PJ.
The 251 cells hang on 43 product-use money cells (32 `C19`, 8 `C16`, 3 `D`):
86 origin cells with 136.0 million EUR in 2019, out of the 3,372 of 6,734
origin cells that pruning removes. That is what an exemption would keep.

The 1 % limit is per cell and against the whole row, so a small industry's
entire oil purchase passes it. The limit on the sum is 5 % per row. Share of
each energy product's 2019 demand that pruning removes, by origin:

| Product | Domestic | Import |
|---|---:|---:|
| `B` | 0.76 % (18 of 30 cells) | 1.11 % (23 of 34) |
| `C19` | 1.71 % (35 of 65) | 0.75 % (47 of 65) |
| `D` | 0.10 % (4 of 65) | 4.79 % (39 of 64) |

Exempting the three products `ProductionSettings.jl` counts as energy (`B`,
`C19`, `D`) keeps 166 of the 3,372 pruned origin cells (257.8 million EUR),
and 7 of the 226 pruned supply cells (4.1 million EUR). If the exempt cells
are no pruning candidates at all, they no longer use the 5 % limits, and
other cells in the same rows and columns move: 27 further purchaser-use cells
are pruned (84.3 million EUR) and 3 are kept (9.0 million EUR). Margin services
do not change. Measured at the model's level, where a purchaser cell is kept
when either the purchaser or the margin table keeps it. The products are real
CPA products from the national supply table, not one product per industry:
6.3 % of 2019 output (34,562 of 547,927 million EUR, 483 cells) lies off the
own-product diagonal, for example `D` made by `iE37_39` and `C19` by `iC23`.
A link in which money drives PJ cell by cell sends these cells to zero in the
first forecast year.

**Jonathan's all-years pruning picks the same energy cells (measured
2026-11-02).** `InputOutputPruning.jl` on `JWP-julian-implementation`
(`2b19fb9`, not merged) applies the same candidate rule to intermediate use
only, freezes margin-service pairs, removes the chosen cells from the data in
every year and rebalances the rest with RAS. Its candidates in `B`, `C19` and
`D` are the same 166 origin cells, 257.8 million EUR, 0.9 % of all purchaser
use of the three products in 2019. Only the timing differs: Martin's rule
cuts the money from the first forecast year; Jonathan's cuts it from the data
years too and moves it to other cells in the same product row and industry
column. Under the plan's map, the 251 PJ cells that lose all their money carry
424 kt fossil `CO2` (0.58 % of fuel `CO2` in mapped resident cells; mostly
diesel, `P17`, in service industries). A further 254 PJ cells lose one origin
(domestic or import): 205.8 PJ and 6.6 Mt `CO2` whose money per PJ changes.
Candidate selection only, before any rebalancing (session script
`pruning_pj_co2.py`, not kept).

### What has a money side

| Plan's map, 2019 | Cells | PJ | Share |
|---|---:|---:|---:|
| Money cell kept in the forecast | 446 | 1,846.0 | 76.7 % |
| Money cell pruned in the forecast | 251 | 12.2 | 0.5 % |
| Natural inputs (`N01`–`N06`) | 33 | 498.3 | 20.7 % |
| Waste (`R28`, `R29`) | 27 | 50.5 | 2.1 % |

`R30` and `R31` have no resident use. By account the gap concentrates where
energy enters the economy: `iB` 94 % (334 PJ of extraction), `iA02` 98 %,
`iA01` 46 %, `iD` 26 %, `iE37_39` 89 % with waste unmapped. Households have a
money side for all of their energy, `iH50` for all but 0.1 PJ.

### Implied prices

EUR per GJ at basic prices, 2019. A CPA cell is not pure energy, so this is
money per PJ of the mapped products, not an energy price.

- **`C19`, oil products: tight.** 63 accounts; overall 10.3; PJ-weighted 10th
  to 90th percentile 9.5–13.7. Households 13.7, `iH50` (577 PJ, mostly bunkers)
  9.5, `iH49` 14.4, `iF` 13.5. The low ones are the energy industries: `iD` 1.5,
  because the base map puts biogas `P25` in `C19` (9.1 without it); `iC19` 6.5;
  `iC23` 6.2.
- **`D`, electricity and heat: tight for end users.** Percentiles 24.3–32.5,
  households 32.5. For comparison, DST-filerne give households 268.4 kr./GJ for
  electricity at basic prices in 2020, 36.0 EUR/GJ. With gas added (`P13→D`):
  households 27.0, services about 23, manufacturing 14–20.
- **The energy industries' own cells are not energy purchases.** `iD`'s `D` cell
  is 1,058 million EUR against 4.6 PJ of electricity, 228 EUR/GJ: trade in
  electricity inside the industry. Add its gas and it is 6.2. `iB` burns 20.9 PJ
  of its own gas against a `D` cell of 15.6 million EUR, 0.75 EUR/GJ.
- **`B`.** The refinery's crude oil, 330.7 PJ at 10.6, looks like a price.
  `iD`'s coal is 16.6, `iC23`'s coal 63.9, `iB`'s own `B` cell 3,285.
- **`C16`, wood: only two accounts.** `iD` 3.9 and households 8.1; the other
  21 accounts run from 0.2 to 1,863. 38 accounts buy 1,548 million EUR of `C16`
  with no wood PJ (`iF` 1,411). `P23→A02` is worse for households: 0.47.
- **`E37_39`, waste: none.** 16 accounts from 0.7 to 35,287. 47 accounts buy
  3,410 million EUR of waste services with no waste PJ, households 1,847. Money
  pays for removing waste, so it runs against the energy flow.

### From basic to purchaser price (measured 2026-11-02)

`qPurchaserUse_p_u` is use at basic prices, whatever its name says. The model's
purchaser value adds the margins carried on the product (`qMarginBundle_p_u`,
from `naio_10_cp1620`) and net product taxes (`vntProduct_p_u`, from
`naio_10_cp1630`, VAT included where the buyer cannot deduct it). EUR per GJ,
DK 2019, plan map; industries are all except `iB`, `iC19` and `iD`:

| | PJ | Basic | Margins | Taxes incl. VAT | Purchaser |
|---|---:|---:|---:|---:|---:|
| `C19`, households | 99.8 | 13.7 | 3.2 | 23.2 | 40.2 |
| `C19`, industries | 754.1 | 10.2 | 0.6 | 1.8 | 12.6 |
| `D`, households | 136.7 | 27.0 | 0.0 | 20.4 | 47.4 |
| `D`, industries | 144.5 | 20.2 | 0.0 | 3.5 | 23.8 |

Households pay more per GJ already at basic prices; taxes and VAT double the
gap. The mixes differ: households' `D` is 56 % heat, 27 % electricity and 17 %
gas, industries' 52 % electricity, 25 % heat and 23 % gas. Industries' `C19` is
76 % residual fuel oil `P19`, mostly shipping. The tax column is one net amount
per product and user: the source does not split VAT from energy and CO2 taxes.

The `D` averages hide spread and one source effect. Across the 59 industries,
the PJ-weighted 10th, 50th and 90th percentiles are 15.5, 21.5 and 23.4 EUR/GJ
(food 15.5, chemicals 15.5, non-metallic minerals 14.0; trade, education and
health about 23). Of households' 3,696 million EUR, 294 is import origin, part
of it residents' purchases abroad that the data step spreads over all household
products; domestic origin alone gives 24.9. On the supply side, `iD` produces
`D` for 7,227 million EUR and supplies 323.3 PJ of `P10`, `P13`, `P26` and
`P27`, 22.3 EUR/GJ; `iE37_39` 516 against 27.2 PJ, 19.0. Domestic-origin use
of `D` equals the supply table's `D` output, 7,743 million EUR.

### Verdict

A coefficient on `qPurchaserUse_p_u` gives a believable price for end users'
oil products (`C19`) and their electricity, heat and gas (`D`, with `P13→D`).
It gives none for natural inputs and waste (22.8 %), for wood outside `iD` and
households, or for the energy industries' own cells. And 12.2 PJ sits in money
cells the model prunes from the forecast. The choice of form, and how those
cells get a driver, is the Julia plan's step 9b.

## The energy key — Julia step 9, DK 2019 and DST-filerne 2020 (2026-11-04)

The team meeting of 2026-11-04 settled step 9b. GAMS-modellen's form is
followed: a price per fuel and buyer (`pEpj_base`). Jonathan ports the energy
market. The Julia data side splits the money for `B`, `C19` and `D` into energy
products and price components with a key. The key is made of Danish prices per
GJ from DST-filerne (2020 only), applied to the country's own PJ, and balanced
by RAS to the buyers' totals (use table) and the sellers' totals (supply table).
The decisions are MO-02 to MO-06 in the Julia register
(`C:\work\GREU_JULIA\model_julia\docs\energy_climate_assumptions.md`). Script
`data/preprocessing/scripts/measure_energy_key_dk_2019.py`, sections A–F; it
reads the Julia data-step CSVs and `energy_and_emissions.xlsx` and writes
nothing. EUR at 7.45 DKK.

### Danish prices per buyer type (DST-filerne 2020, section A)

EUR per GJ. Taxes are the five product taxes (energy, CO2, SO2, NOx, PSO); VAT
is separate. Buyer types: households (`cons_hh`), industries (`cons_inter`,
public sector `off` included), exports.

| Product | Buyer | PJ | Basic | Margins | Taxes | VAT | Purchaser |
|---|---|---:|---:|---:|---:|---:|---:|
| Electricity | households | 37.9 | 36.0 | 0.0 | 30.1 | 16.4 | 82.6 |
| | industries | 79.0 | 30.0 | 0.0 | −0.1 | 1.2 | 31.1 |
| | exports | 42.2 | 18.5 | 0.0 | −5.3 | 0.0 | 13.2 |
| District heat | households | 66.4 | 27.2 | 0.0 | 3.5 | 7.5 | 38.2 |
| | industries | 35.9 | 20.6 | 0.0 | 3.5 | 2.1 | 26.1 |
| Grid gas incl. biogas | households | 24.8 | 12.4 | 0.0 | 8.2 | 5.1 | 25.6 |
| | industries | 59.8 | 11.4 | 0.0 | 2.8 | 0.3 | 14.5 |
| | exports | 60.0 | 2.7 | 0.0 | 0.0 | 0.0 | 2.7 |
| Gas from extraction | industries | 144.6 | 2.5 | 0.0 | 0.0 | 0.0 | 2.5 |
| Biogas | industries | 21.2 | 9.6 | 0.0 | 0.1 | 0.0 | 9.7 |
| Diesel for transport | households | 29.3 | 10.2 | 4.2 | 12.1 | 6.6 | 33.0 |
| | industries | 102.4 | 9.8 | 3.4 | 9.8 | 1.1 | 24.1 |
| Gasoline for transport | households | 46.2 | 8.9 | 4.6 | 20.1 | 8.3 | 41.9 |
| | industries | 5.6 | 9.2 | 4.7 | 19.4 | 6.3 | 39.5 |
| Crude oil | industries | 305.5 | 7.0 | 0.0 | 0.0 | 0.0 | 7.0 |
| Coal | industries | 41.4 | 2.1 | 0.2 | 0.5 | 0.0 | 2.8 |

Net taxes can be negative (electricity: industries −0.1, exports −5.3), so the
tax split needs GRAS or a sign rule. Industries pay some VAT that they cannot
deduct, for example the public sector. Oil and gas were cheap in 2020: crude is
7.0 EUR/GJ here against 10.6 for the refinery's crude in the 2019 use table
(MO-02, "overturned if"). Exports have their own, lower prices, so they are a
buyer type of their own in the key.

### What carries no money, and what lies outside the three (sections B and D)

DST-filerne: 128.1 PJ of 1,789.3 PJ resident use has no money. That is
renewable 66.4, waste 41.6, heat pumps 13.1, wood waste 6.9 and waste oil 0.
GAMS-modellen carries these in PJ only (`energy_markets.gms:203`). Outside `B`,
`C19` and `D` lie wood pellets 5.12, firewood 1.46 and straw 0.61 bn kr at
purchaser prices, of 184.8. Liquid biofuels, 2.75 bn kr, are supplied by the
refinery in PEFA (7.8 of 9.9 PJ in 2019), so they belong in `C19`. Wood `P23`
has sellers without `C16` money: farming `iA01` 18.0 PJ and forestry `iA02`
35.9 PJ (straw and forest wood are `A01`/`A02`). `C16` is at least 98.5 %
non-energy ("PRODCOM — `CPA_C16`" above).

### Gas, biogas and the sellers (sections C and D)

DST-filerne 2020:
- **Gas from extraction.** Extraction produces 51.5 PJ (at 1.3 EUR/GJ). Gas
  distribution buys 131.2 PJ at 2.8, and extraction's own use (13.4 PJ) has no
  money.
- **Grid gas incl. biogas.** Gas distribution sells 143.6 PJ at 8.0. Households
  buy 24.8 PJ at 12.4, power and heat plants 21.0 at 6.8 and industries at
  8.5–9.7. 60.0 PJ is exported at 2.7.
- **Biogas.** Gas distribution sells 21.2 PJ at 9.6. Of it, 14.5 PJ is bought
  back by gas distribution itself, upgraded into the grid gas, and 5.9 by the
  plants.

The supply table, 2019, mio EUR:

| Product | Sellers | Imports |
|---|---|---:|
| `B` | `iB` 3,766, `iC23` 82, `iC20` 1 | 2,891 |
| `C19` | `iC19` 4,205, `iC23` 7, `iC20` 2 | 8,475 |
| `D` | `iD` 7,227, `iE37_39` 516 | 972 |

With MO-06 (bulk gas in `B`, grid gas and biogas in `D`), every P-code in the
three products is supplied in PEFA by a seller with money for its product. The
only exception is 0.1 PJ of `P24` from `iC10_12`. Under the earlier plan map,
biogas `P25` sat in `C19`, which no `P25` seller sells. Gas exports belong to
`D`: DST-filerne book them as grid gas.

### Money that is not energy (section E)

`B` by buyer, 2019, mio EUR:

| Buyer | `B` money | PJ of `B` fuels |
|---|---:|---|
| Construction `iF` | 235 | 0.3 |
| Cement etc. `iC23` | 189 | 7.4 |
| `iN80_82` | 48 | 0.3 |
| Capital formation | 38 | none |
| Households | 38 | none (their gas is `D`) |
| Extraction `iB` | 538 | 20.5 of its own gas |

These cells hold quarrying products and mining services. The buyers whose `B`
is energy are the refinery (3,497 for 330.7 PJ of crude, 10.6 EUR/GJ), exports
(1,592 for 107.7 PJ of crude and 2.6 PJ of coal) and `iD` (556 for bulk gas and
coal). `iD`'s `D` cell is 1,058 against 655 at Danish prices on the fuel it
takes as `D`: the gas it burns, 28.1 PJ after the MO-06 split, biogas 18.5 and
electricity 4.6. The rest is trade within the industry. Without a remainder
for these cells, RAS would load the non-energy money onto the little energy
they carry.

### The `D` example as a balancing test case (section G, 2026-11-09)

Every buyer of `D` in the use table, 5 products × 65 buyers, 258 positive
starting cells. Inventory change (`INV`, 55.1 mio EUR) is PEFA's inventory
account (13.2 PJ of gas into storage); without that link it has money and no
starting cell. Row and column totals both sum to 8,714.474 mio EUR. A plain
RAS converges in 16 iterations to 0.0001. It loads `iD`'s 1,058 onto 603 of
gas, 210 of biogas and 244 of electricity, against 655 at the start: the
non-energy money of "Money that is not energy" above, in the test case.
`--write` saves it as `start.csv`, `rowtot.csv` and `coltot.csv` (long tables,
`year,row,col,value`) with a README in
`data/preprocessing/data/gras_test_d_dk2019/`, for Thomas Thomsen's Julia port.

### The `D` example (section F; sent to Thomas Thomsen, DREAM, 2026-11-04)

The starting cells use one DST price per product, all resident buyers, basic
prices: electricity 31.96, heat 24.88, grid gas 11.69 and biogas 9.63 EUR/GJ.
The starting table against the buyers' totals:

| Buyer | Start | Total |
|---|---:|---:|
| Households | 3,381 | 3,696 |
| Food `iC10_12` | 421 | 298 |
| Retail `iG47` | 257 | 206 |
| `iD` | 655 | 1,058 |

The sellers' starting values against their money, and the scale factor:

| Seller | Money | Start | Scale |
|---|---:|---:|---:|
| `iD` | 7,227 | 7,107 | 1.017 |
| `iE37_39` | 516 | 714 | 0.723 |
| Imports | 972 | 1,676 | 0.580 |

The sellers' totals per energy product are electricity 4,092, heat 2,705, grid
gas 1,654, biogas 257 and `P10` 7. They sum to 8,714 mio EUR, which equals the
buyers' total of `D`. The import-origin `D` money, 972 mio EUR for 52.4 PJ of
electricity, includes residents' purchases abroad spread by the data step
(see "From basic to purchaser price").

## Eurostat's price data for Denmark, as published (2026-11-09)

Thomas Nyvang asked (Teams, 2026-11-09) to see the price data that exists,
loaded unchanged, before the energy key and RAS. Downloaded by
`data/preprocessing/scripts/download_energy_prices_dk.py` into
`data/preprocessing/data/eurostat_energy_prices_raw/` (DK only, no code
filtered on the server) and laid out by `build_energy_prices_dk_overview.py`
in `data/preprocessing/data/energy_prices_dk_overview.xlsx` (Danish sheets;
only differences and sums of published columns are computed).

**What exists for Denmark.**
- Electricity and gas prices, households and non-households by consumption
  band, half-yearly 1985–2026, at three tax levels (`X_TAX`, `X_VAT`,
  `I_TAX`). No all-bands row in the half-yearly data for DK.
- The same split into components, annual 2017–2025: energy and supply,
  network, taxes (incl. VAT) and their parts. The parts add up to
  `TAX_FEE_LEV_CHRG` in every row (largest gap 0.0001). Household electricity
  2020 all bands: energy and network 192.5, taxes excl. VAT 214.0, VAT 101.6,
  total 508.1 kr./GJ, as in "Implicit energy prices" above.
- Environmental taxes paid by industry and by households, 1995–2024
  (`env_ac_taxind2`): energy taxes 2,044.5 mio EUR for all industries in 2019,
  of which `C` 311.6, `H` 360.7, `D` 128.0. Totals, no fuel split.
- The use table's three layers for `B`, `B05`–`B09`, `C19` and `D` by user,
  2015–2022 (2023 not yet published). VAT is not separate.

**Non-household electricity: the "VAT" trap is the refund.** For
businesses the gap between `X_VAT` and `I_TAX` is large: band 500–1,999 MWh,
2019-S1, 0.071 against 0.236 EUR/kWh. `X_VAT` excludes VAT *and other
recoverable taxes*; Danish businesses have most of the electricity tax
refunded, which puts it in that gap. Confirmed 2026-11-16 by Denmark's
reference metadata for `nrg_pc_204` (see "The energy key — numbers behind the
plan of 2026-11-16").

**Households' `D` differs from Julia-modellen's data.** Eurostat, 2019, basic:
3,522.58 mio EUR (domestic 3,402.44, imports 120.13). Julia-modellen's
`qPurchaserUse_p_u` for `D`, `C`: 3,696.14 (imports 293.70). The 173.57
difference is `InputOutputData.jl`'s `resident_purchase_imports`: residents'
purchases abroad (`OP_RES`, 6,202.69) spread as imports over households'
product mix. For the energy key it is money that is not energy bought in
Denmark. The GRAS test case of section G uses Julia-modellen's total.

**`B` split by user (2019, basic, mio EUR).**

| User | `B` | `B05` coal | `B06` crude, gas | `B08` quarrying | `B09` services |
|---|---:|---:|---:|---:|---:|
| Refinery `C19` | 3,497.3 | 0 | 3,497.0 | 0.4 | 0 |
| Energy supply `D` | 556.1 | 72.2 | 483.9 | 0 | 0 |
| Construction `F` | 235.2 | 0 | 17.6 | 168.8 | 48.8 |
| Cement etc. `C23` | 188.7 | 10.7 | 0 | 176.0 | 0 |
| Households | 36.6 | 0 | 0 | 36.6 | 0 |
| Exports | 1,592.3 | 7.3 | 1,179.2 | 122.6 | 282.8 |

The energy in `B` is `B05` and `B06`. This answers most of "Money that is not
energy" for `B` in Denmark with published data. Whether the supply table has
the same split, and whether other countries publish it, is not checked.

## The energy key — numbers behind the plan of 2026-11-16

Measured for the plan in `C:\work\GREU_JULIA\model_julia\docs\energy_key_plan.md`.
All numbers are Denmark 2019, read from Julia-modellen's data CSVs
(`energy_prices.csv`, `energy_balance.csv` and the three `input_output_*.csv`
for use, margins and net product taxes). They were read with one-off commands,
not by a script: `measure_energy_key_dk_2019.py` gets a section for them when
the build starts. Money is mio EUR at basic prices; PJ is Eurostats
energitabel.

**`B06` (crude oil and gas) by buyer.**

| Buyer | Domestic | Imports | Sum | PJ | EUR/GJ |
|---|---:|---:|---:|---|---:|
| Refinery `iC19` | 1,241.19 | 2,255.79 | 3,496.98 | 330.71 crude | 10.57 |
| Exports | 1,175.85 | 3.31 | 1,179.16 | 107.72 crude | 10.95 |
| Inventories | −55.87 | −103.18 | −159.05 | −15.11 crude | 10.53 |
| Energy supply `iD` | 280.09 | 203.83 | 483.92 | 139.14 gas | 3.48 |
| Construction `iF` | 0.66 | 16.92 | 17.58 | none | – |
| Sum | 2,641.92 | 2,376.67 | 5,018.59 | | |

- Every buyer buys one energy product. Crude oil: 4,517.09 for 423.32 PJ,
  10.67 EUR/GJ. Gas: 483.92 for 139.14 PJ. The value of each product is then
  fixed by published numbers, and sellers' totals per product built from a key
  cannot also hold. This is why the two-step form of MO-03 does not fit `B06`.
- `iD`'s PJ is the gas it sells on (its supply of `P13`, 139.14), as in
  MO-06. It equals what `iB` and imports supply, 115.74 + 43.93 = 159.67,
  less the 20.51 PJ `iB` uses itself: 139.16.
- Crude oil balances in PJ: `iB` 215.74 and imports 207.58 supply 423.32.
- `iB` buys no `B06`. Its 538.1 of `B` is not coal, crude or gas.
- `iF`'s 17.58 has no PJ of crude or gas behind it.

**`B05` (coal) by buyer.** All imports, 149.56 for 61.69 PJ.

| Buyer | Money | PJ of `P09` | EUR/GJ |
|---|---:|---:|---:|
| Energy supply `iD` | 72.19 | 33.51 | 2.15 |
| Inventories | 50.83 | 21.28 | 2.39 |
| Cement etc. `iC23` | 10.67 | 2.75 | 3.88 |
| Exports | 7.25 | 2.65 | 2.74 |
| Food `iC10_12` | 6.82 | 1.12 | 6.09 |
| Agriculture `iA01` | 1.00 | 0.22 | 4.5 |
| Extraction `iB` | 0.80 | 0.16 | 5.0 |

**Inventories: money and PJ.**

| Row | Money | PJ in Eurostats energitabel (use by `inventories`) |
|---|---:|---|
| `B05` | 50.83 | `P09` +21.28 |
| `B06` | −159.05 | `P12` −15.11 |
| `C19` | −196.16 | `P14` −0.60, `P15` −1.71, `P18` −2.74, `P19` −24.26, `P20` −0.15, `P21` +11.44, `P24` +0.16 |
| `D` | 55.06 | `P13` +13.22 (gas into storage, MO-06) |

- Only `C19` has inventory changes of both signs. In the other rows the
  inventory column holds one energy product, and money and PJ agree in sign.
- Also in the account, outside the three rows: `P11` +0.40, `P23` −16.05,
  `R31` +8.48; on the supply side `R28` 29.58 and `R29` 15.26.

**Net product taxes (`vntProduct_p_u`): the negative cells.**

- `D`, 2019: 14 negative cells, −185.06 in all, in a total of 3,134.20.
  Exports −157.38, `iD` −11.21, `iA01` −7.10, `iE36` −2.19, `iF` −2.16,
  `iC22` −2.09; the other eight are each above −1. Households +2,788.05.
- `D`, exports only, earlier years: −261.75 (2017) and −160.76 (2018), the
  single negative cell in each year.
- `B` and `C19`, 2019: negative only on inventories (−0.23 and −0.04).
  Households' `C19` +2,317.00.

**Margins (`qMarginBundle_p_u`), 2019.** `D` has one cell, 0.0. `C19` has 65
cells, 791.9 in all, households 322.0. `B` has 27 cells, 401.3 in all, the
largest `iF` 171.8, the smallest −2.9.

**Own-product cells and final uses, 2019.** `C19` bought by `iC19`: 108.17.
`D` bought by `iD`: 1,058.32. Government and capital formation buy no `B`,
`C19` or `D`, except capital formation's 38.44 of `B`.

**In DST-filerne, sellers' and buyers' value agree per energy product
(measured 2026-11-17).** `energy_and_emissions.xlsx`, 2020, `basic`, bn DKK:
supply 152.3287 (production 88.751, imports 63.577), use 152.3296. For 19 of
the 20 priced products the two sides are equal to four decimals; firewood
differs by 0.0009 (0.08 %). Read with a one-off command. GAMS-modellen builds
sellers' prices (`pY_CET`, `pM_CET`) and buyers' prices (`pEpj_base`) from
these columns (`data_from_GR.gms:527`, `564-565`), so the gap it carries as
`vDistributionProfits` (`energy_markets.gms:205-207`) is zero in the data
this file holds. Buyers still pay different prices per GJ: electricity
households 268.4, industries 223.5, exports 138.0 DKK/GJ; district heat
households 202.8, industries 153.1. The gap opens after the data year, when
the buyers' mix moves and each buyer's `fpE` stays fixed. Not run: what
GAMS-modellen computes at t1, where it sets 2019 prices equal to 2020
(`energy_markets.gms:357`).

**The electricity-tax refund is in Eurostat's own metadata.** Denmark's
reference metadata for `nrg_pc_204` (compiled by the Danish Energy Agency;
`https://ec.europa.eu/eurostat/cache/metadata/EN/nrg_pc_204_sims_dk.htm`, read
2026-11-16) lists the recoverable part of each tax for non-household
consumers:

| Bands | Tax | Component | Recoverable |
|---|---|---|---|
| IA–IG | VAT | VAT | 100 % |
| IB–IG | Electricity tax | Other taxes | 99–100 % |
| IA–IG | PSO | Renewable taxes | at most 85 % |

"The electricity tax is almost competely refundable for non-household
consumers in the consumer bands IB-IG." The PSO refund is for consumers with
an electricity intensity of at least 20 %. The components (`nrg_pc_205_c`) are
therefore before refunds, and only `X_VAT` is after them. The metadata also
says the environmental component "includes the excise duties", which does not
agree with the table's "Other taxes"; our components add up either way.

## The energy key by origin — DK 2015-2019 (measured 2026-11-26 and 2026-11-27)

Two ways to split the money for `B05`, `B06`, `C19` and `D` into energy
products, domestic and imported apart, run on the key and the GRAS input
from `build_energy_key_dk.py`. Scripts and cells are in
`C:\work\GREU_JULIA\model_julia\docs\archive\thomas_method_test_2026-11-26\`
(excluded from git): `thomas_origin_check.py` for Thomas Nyvang's method from
his note "Opdeling af et økonomisk produkt i energiprodukter" (2026-11-25),
and `joint_origin_check.py` for the joint form (SUT-RAS as GRAS) run once per
origin. In both, the key gives the relative prices, and the key script's
rules for money that is not energy, held inventories, households' purchases
abroad and the gap between the two sides apply per origin, because the note
has no rules for these.

**Where the money is imported (2019).** `D` 11 % (972 of 8,714 mio EUR),
`C19` 67 % (`iH50`'s 5,440 is all imported), `B` 43 %. In `D` only
electricity is imported (52.4 of 150 PJ); imported `P13` is bulk gas in
`B06` (MO-06). All coal is imported, so `B05` has no domestic sellers.

**Table-years balanced, of 5 per table.**

| | `D` | `C19` | `B05` | `B06` |
|---|---|---|---|---|
| Thomas Nyvang's method, without origin | 5 | 5 | 5 | 0 |
| Thomas Nyvang's method, with origin | 5 | 4 | 5, with a rule for coal | 0 |
| The joint form, without origin | 5 | 5 | 5 | 5 |
| The joint form, with origin | 5 | 5 | 5 | 5 |

- Without the coal rule, his method with origin balances 9 of 20. The rule
  says that all coal is imported; his note does not have it.
- `B06` fails in his method because each buyer buys one energy product
  (2019: refinery crude 3,497, exports crude 1,179, `iD` gas 484 mio EUR).
  The buyers' money fixes the product totals, and totals locked to price x PJ
  cannot also hold. With the totals taken from the buyers, `B06` balances in
  all five years.
- `C19` 2019 fails in his method with origin: the imported part of the `P21`
  inventory exceeds `P21`'s locked import value.
- The joint form with origin needs no extra rule. `B05` has an import table
  only.

**Prices.** Buyer cells of at least 0.5 PJ whose price per GJ is more than
twice the energy product's average over buyers, all 20 table-years: 16 in the
joint form without origin, 25 in the joint form with origin, 34 in his method
with origin.

| DK, EUR/GJ | Joint form, without origin | Joint form, with origin | His method, with origin |
|---|---:|---:|---:|
| `iD`'s electricity, 2019 | 57.4 | 71.6 | 83.6 (domestic part 148) |
| Exports' imported jet fuel, 2015-2016 | – | 5-7 | about 0 |

- In his method the import price is k times the average, one k for all
  energy products. For `D`, k is 0.31-0.59: imported electricity costs a third
  to half the average, probably because domestic `D` carries the grid.
  Exported electricity 2019: domestic 40.9 and imported 14.5 EUR/GJ, against
  24.8 for both in the joint form without origin.
- Jet fuel at about 0: air transport's (`iH51`) imported money uses up the
  locked import value of `P15`, and his quantity step still gives exports
  13-15 PJ.
- Without origin, his prices are mostly within 10-15 % of the joint form's.

**Inventories by origin (measured 2026-11-27, for the build).** The inventory
column's money by origin, mio EUR, against two simple rules:

| | Money, domestic | Money, imported | Each origin scaled alone | Total split by the import share: gap |
|---|---:|---:|---|---:|
| `C19` 2015 | 300.8 | 354.3 | fits | 185.8 |
| `C19` 2016 | 62.1 | 189.6 | fits | 37.1 |
| `C19` 2017 | 210.7 | −124.1 | fits | total's sign disagrees with PJ |
| `C19` 2018 | 263.4 | −261.9 | imported sign disagrees | 262.5 |
| `C19` 2019 | −103.1 | −93.1 | domestic sign disagrees | −135.4 |
| `B06` 2017-2019 | | | fits | 25-37 |

- Each rule fits where the other fails. The build tries a third first: the
  total split by energy product as without origin, then each product's cell
  split by origin with a GRAS whose cells stay between zero and the product's
  total. It fits `C19` 2015, 2016 and 2019 and `B06` 2017-2019; the rest falls
  back to each origin scaled alone.
- `C19` 2018 fits no rule: the total is +1.5 against domestic +263.4 and
  imported −261.9, so the imported part would need cells of the wrong sign.
- `D` books 0.6-3.6 mio EUR of imported inventory money a year, but its only
  imported energy product, electricity, has no inventory.
- With the rule, the reference result (`build_energy_key_dk.py`, 35 tables)
  differs from `joint_origin_check.py` by a median of 0.04 % per buyer cell
  of at least 1 PJ; the largest differences are in `C19` 2017, whose
  inventory is now held instead of left out. 27 buyer cells are priced above
  twice the product's average, against 25.

### Each buyer's own import share (measured 2026-12-03)

Today each buyer's PJ of an energy product is split by origin with one import
share per product (imports over total supply in Eurostats energitabel). Each
buyer's money by origin says otherwise, 2019:

| Buyer, energy product | Import share today | Buyer's import share of its money | EUR/GJ domestic / imported today |
|---|---:|---:|---|
| Shipping `iH50`, `P19` (568 PJ) | 0.91 | 1.00 | 0.47 / 10.36 |
| Exports, crude `P12` (108 PJ) | 0.49 | 0.00 | 21.42 / 0.06 |
| Refinery, crude `P12` (331 PJ) | 0.49 | 0.65 | 7.36 / 13.91 |
| Households, electricity (37 PJ) | 0.35 | 0.03 | 46.49 / 9.22 |
| Air transport `iH51`, jet `P15` (46 PJ) | 0.93 | 1.00 | 0.11 / 14.38 |

If each buyer's PJ were split as its money, the buyers' imports would not
match the energy account's imports: electricity 17.8 PJ against 52.4; diesel
27.0 against 2.6; gasoline 37.5 against 16.9; heating gasoil 75.3 against
106.8. The money's share is one per money product, while imports differ by
energy product within `C19`. For electricity the two meanings of "imported"
differ: the energy account books where the energy crossed the border, the
use table who sold it. Danish electricity companies import and resell
(MO-07), so most physically imported electricity reaches buyers as domestic
money.

Tested (scratchpad prototype, not built): per energy product, a GRAS on
buyers x origin, rows each buyer's PJ, columns the domestic and imported PJ
of today (so imports per energy product are kept), starting from each
buyer's money split. All tables and years converge; supply equals use per
energy product and origin. Over 2015-2019:

- Money in buyer cells whose imported and domestic price differ by more than
  2x: 34.1 of 105.8 bn EUR, against 77.2 today. The large cells above get one
  price for both origins (shipping 11.7 / 9.5, crude exports 10.95 / 10.75,
  refinery 10.7 / 10.5).
- Number of such cells: 1,859, against 1,606 today; above 5x: 796 against
  610. Small cells get worse, for example `iH51`'s domestic jet at 93.7.
- Electricity: exports take 72 % of their electricity as imported (35 %
  today); their domestic electricity rises to 43.2 EUR/GJ, imported 13.6.
  Households 15 % imported, 40.5 / 21.2.
- Money moved between energy products: 6.2 of 118.1 bn EUR, mostly exports
  and households (`C19` exports' gasoline 2019 −221, heavy fuel oil +171).
  MO-07's trade changes with it (`D` 2019: 436 to 478 mio EUR).

A full fix gives each buyer one price per energy product for both origins,
which needs both origins balanced together (buyer x product x origin), not
one table per origin.

## Margins and product taxes against the energy key — DK 2019 (measured 2026-11-30)

Eurostat's margins (`qMarginBundle_p_u`, `cp1620`) and net product taxes incl.
VAT (`vntProduct_p_u`, `cp1630`) per buyer of `B05`, `B06`, `C19` and `D`,
against the key's rates (DST-filerne 2020) times each buyer's PJ from
`EnergyMoneyData.jl`. Mio EUR.

- Margins lie on `C19` only (791.9) and a little on coal (3.5). `D` and `B06`
  have none.
- Net product taxes: `C19` 3,667.0, `D` 3,134.2, coal 6.7, `B06` none.
- Households: taxes on `D` 2,788.1 against key x PJ 2,866.8 (97 %); on `C19`
  2,317.0 against 2,270.4 (102 %); margins on `C19` 322.0 against 450.2.
- Industries: `C19` taxes 1,349.6 against 3,076.0 and margins 469.5 against
  2,018.3, because the key gives shipping's 577 PJ of bunker fuel Danish
  rates; one factor per buyer absorbs it.
- DST-filerne book PSO as negative in 2020: −3.15 EUR/GJ on electricity for
  households and industries, −5.28 for exports. Exports' net taxes on `D`:
  −157.4 against key x PJ −166.7.
- `D` 2019 has 14 negative net-tax cells, −185.1 in all: exports −157.4 and
  13 industries −27.7, where key x PJ is positive (`iD` −11.21 against 92.32,
  `iA01` −7.10 against 19.86). Earlier years have exports only.
- Eurostat's environmental tax account (`env_ac_taxind2`, `vtEnergy_x_d`),
  2019: households' energy taxes incl. CO2 3,264.0 against key x PJ 3,221.1
  (energy 2,987.6 + CO2 233.5); households' CO2 tax 232.3 against 233.5.
  Industries 2,044.5 against 3,304.3, again the bunkers. This is a second set
  of totals for energy and CO2 taxes per payer.

**Per payer and year (measured 2026-11-30, after Thomas Nyvang asked for
both the net tax per energy product and the split by tax type).** Mio EUR;
"key" is the key's energy and CO2 tax rates x PJ.

| | Households: env account | Households: key | Industries: SUT net taxes on `B05`, `B06`, `C19`, `D` | Industries: env account |
|---|---:|---:|---:|---:|
| 2015 | 3,545.5 | 3,156.6 (env 112 %) | 2,360.2 | 2,477.4 |
| 2016 | 3,614.4 | 3,237.4 (112 %) | 2,389.6 | 2,536.9 |
| 2017 | 3,451.1 | 3,185.9 (108 %) | 2,253.8 | 2,410.3 |
| 2018 | 3,407.8 | 3,184.2 (107 %) | 2,373.7 | 2,368.1 |
| 2019 | 3,264.0 | 3,221.1 (101 %) | 1,859.9 | 2,044.5 |

- Households' CO2 tax fits in every year (env 232-247 against key 228-237).
  The gap in energy taxes shrinks from 2015 to 2019, as the PSO tariff did
  (phased out from 2017). DST-filerne 2020 book PSO as a net subsidy. Not
  verified: whether Eurostat counts PSO as an energy tax.
- Industries: in 2019, 38 of 64 industries pay more energy tax in the env
  account than their whole net product tax on `B05`, `B06`, `C19` and `D` in
  the SUT, 444.8 in all (2015: 36, 392.9). Examples, 2019: `iD` env 128.0
  (CO2 112.5) against SUT −5.1; `iE37_39` 52.8 (CO2 27.7) against 26.7; `iB`
  24.1 against 7.9. Probable causes: taxes on waste burned for heat (`R28`,
  `R29`, no money in `B`, `C19` or `D`), on gas the extraction industry
  burns from its own production (`iB`'s own use is 0 by MO-06), and refunds
  booked differently in the two accounts. The env account cannot be a total
  per industry inside the SUT's net taxes.
- **PSO is an energy tax in the env account.** DST's green taxes (`MREG21`,
  the source of `env_ac_taxind2` for Denmark; its total 2015 6,029.9 against
  Eurostat 6,022.9) list "2.6 PSO-afgift" under energy taxes: 980.1 (2015),
  1,013.8, 695.8, 545.0, 174.6 (2019), 248.7 (2020), the tariff paid, gross.
  The SUT's net product taxes are net of product subsidies, which carry the
  PSO support: exports' net tax on `D` is −157 to −265 a year. DST-filerne's
  `pso_tax` is the net, negative in 2020. `MRS1` gives energy taxes per payer
  (households 2019 3,271.0, industries 2,048.9) but not per tax item.
- "2.9 CO2-emissionsafgift": 48.1 (2015) to 189.9 (2019). Industries' CO2 tax
  in the env account exceeds the key's split (below) by 189.5 in 2019, so
  this item is probably not paid on the energy products bought. DST's
  documentation does not define it (read 2026-11-30); its revenue from
  selling CO2 allowances was 1.4 bn DKK in 2018 and 1.2 bn in 2019 (analysis
  44684), which does not match the item year by year.
- The SUT's net taxes are net of product subsidies, and the PSO support
  appears to be one: exports pay no Danish taxes, yet their net tax on `D` is
  negative.
- **Prototype of the split (2026-11-30,** scratchpad
  `margins_taxes_check.py`, not yet in the key script): per buyer, money
  product and year, the SUT total is split into energy products and types
  from the key's rates x PJ, one GRAS factor with signs kept (positive cells
  x r, negative cells / r). All totals met. Left over: margins on `C19`'s
  inventories (−0.6 to 6.4) and exports' `C19` margins (0.3-0.4), which have
  no key rate; taxes under 0.05. Tax factors per buyer of at least 1 PJ,
  median 0.76-1.35, the largest 5.7 (`iH49`'s electricity). After the split,
  households' energy taxes against the env account: 3,303.3 against 3,545.5
  (2015), 3,210.1 against 3,264.0 (2019); CO2 234.7 against 232.3 (2019).
  Industries 1,770.7 against 2,044.5 (2019). Households' purchaser prices
  2019 against DST-filerne 2020: electricity 78.7 (82.6), heat 36.4 (38.2),
  gas 25.7 (25.6), petrol 44.5 (41.9), diesel 37.1 (33.0) EUR/GJ. The PSO type
  is negative in every year (2015 −564, 2019 −604), because the key's rates
  are 2020's; the split between PSO and the other types is uncertain in
  2015-2016, the total is not.
- GAMS-modellen keeps the types: duties per `etaxes` (`EAFG_tax`, `CO2_tax`,
  `SO2_tax`, `NOx_tax`, `PSO_tax`, ...) and VAT apart
  (`energy_and_emissions_taxes.gms`), margins per trade industry
  (`i_energymargins`: 45000, 46000, 47000).
- **DST-filerne's rates against splits without them, judged by Eurostat's
  price components (measured 2026-12-01,** scratchpad
  `dst_vs_eurostat_taxes.py`, after Thomas Nyvang asked whether DST-filerne
  add enough over Eurostat). Households' net taxes incl. VAT on `D` per GJ,
  after the split; Eurostat is `nrg_pc_204_c` / `nrg_pc_202_c`, all bands,
  `TAX_FEE_LEV_CHRG` (VAT included), gas converted from GJ gross to net with
  1.108:

  | EUR/GJ | DST-filerne's rates | by basic value | by PJ | Eurostat |
  |---|---:|---:|---:|---:|
  | Electricity 2017 | 47.3 | 27.3 | 20.8 | 48.4 |
  | Electricity 2018 | 49.3 | 28.6 | 21.4 | 48.0 |
  | Electricity 2019 | 45.2 | 26.5 | 20.0 | 44.0 |
  | Gas 2017 | 13.5 | 10.6 | 20.8 | 15.1 |
  | Gas 2018 | 14.0 | 10.5 | 21.4 | 15.2 |
  | Gas 2019 | 12.9 | 10.1 | 20.0 | 14.6 |

  Without the conversion Eurostat's gas is 13.1-13.7. Heat gets 10.7-11.6
  with the rates against 20-22 without; biogas 0.1 against 7-21. In `C19`
  (no Eurostat price per product), 2019: petrol 29.1 with the rates against
  20.6 by basic value, diesel 19.0 against 25.5, liquid biofuel 13.8 against
  56.8. Eurostat's components cover electricity and gas only, from 2017, and
  non-households' taxes include the refunded electricity tax, so they are not
  comparable to the SUT's net taxes for industries.

### Tax rates above 100 % (checked 2026-12-07)

Thomas Nyvang's report (`reports/output_EnergyMarginsTaxes.jl`) divides each
buyer's taxes on an energy product by its basic money in `energy_money.csv`.
2019: 150 of 696 cells above 100 %, 36 above 300 % (2015-2018: 8-60 above
300 %). Most are real. DST-filerne's own rates, taxes over basic price per GJ:
petrol 279 % for industries and 320 % for households (energy tax 17.6-18.4,
CO2 tax 1.7, VAT 6.3-8.3 against a basic price of 8.9-9.2 EUR/GJ); diesel
112 % and 182 %; liquid biofuel 121 %. The cells' medians follow them: petrol
298 %, diesel 94 %, biofuel 122 %, electricity 3 % (key 4 % for industries).

Cells above 300 % and above 1.5 times the key's rate: 3-29 a year, holding
1-14 mio EUR of basic money (2019: 17 cells, 13.0 mio EUR; the largest rate
2,491 %, `iC23` petrol 2016, 0.01 mio EUR). Above 1,000 % in 2015-2019:
9 cells, all below 0.2 mio EUR of basic money (`iC23` petrol 2016-2019 and
biofuel 2016, `iH51` diesel 2017-2019, `iA03` petrol 2019). Three causes:

- **A basic price too low**, from the split by origin ("Each buyer's own
  import share" above): `iH51` diesel 0.24 EUR/GJ, `iA03` diesel 1.85,
  `iC23` petrol 4.46 (2019).
- **Taxes per GJ above the key where VAT cannot be deducted**: public
  services (`iO`, `iP`, `iQ86`, `iQ87_88`, `iR90_92`) pay 45-51 EUR/GJ on
  petrol and finance and real estate (`iK64`-`iK66`, `iL`) 37-46, against
  about 30 for most other industries, as GRAS meets their total `C19` tax.
  The key has one industry type (decision 3's fourth buyer type, not built).
  The same holds for electricity without high rates: `iO`, `iP`, `iQ86`,
  `iQ87_88`, `iK64` pay 3.8-6.4 times the key's taxes x PJ on `D`, `iH49`
  12.6-17.9 times.
- **A buyer's tax the key puts nowhere** (Thomas Nyvang's example, 2026-12-07:
  `iC23` petrol 2019, 1,273 %). Eurostat's use table gives `iC23` 22.4-27.2
  mio EUR of net taxes on `C19` a year; the key's rates x PJ give 11.6-12.4.
  6.7-15.1 of its 8.7-16.9 PJ is `P21` (petroleum coke), which carries no tax
  for industries in the key, and GRAS keeps a zero at zero, so the whole total
  lands on its other 1.8-2.0 PJ: 1.85-2.2 times the key's taxes per GJ every
  year (2019: petrol 56.8 EUR/GJ against 25.6). With the basic price at 0.49 of
  the key's (4.46 against 9.18 EUR/GJ; domestic 3.60, imported 9.15), the rate
  is 4.6 times the key's 279 %. Whether `iC23`'s petroleum coke pays some tax
  is not known; the key has one rate per energy product for all industries.

The report's rest and X rows have no rate above 100 % in any year.

## PJ that follow money — what the energy key gives the physical account, DK (measured 2026-12-08)

Checks for the physical account in Julia-modellen, where each buyer's PJ is
to follow its quantity in money (`energy_account_plan.md` in
`C:\work\GREU_JULIA\model_julia\docs`). Sources: `energy_money.csv` (the key),
`energy_balance.csv` (Eurostats energitabel), the model's purchaser-use CSV.

**Coverage, 2019.** 695 cells (energy product x buyer, buyers being
industries, households, exports and inventories) carry both money and PJ. In
each, the key's PJ equal Eurostats energitabel to 1e-13 PJ. No cell has PJ
without money, money without PJ, or opposite signs; 12 inventory cells are
negative in both. 696 cells when split by money product as well (`P13` lies in
`B` and `D` for one buyer). Without money: natural inputs 498 PJ (`N01` 334 in
`iB`, wind 58, solar 18, biomass 88), wood `P23` 122 (`iD` 77, households 35),
waste `R28`/`R29` 50, `iB`'s own gas `P13` 20.5 (1,150 kt fossil CO2).
2017 and 2018 the same pattern (P-code use without money 150 and 160 PJ, all
wood and `iB`'s own gas).

**Pruning.** `InputOutputPruning.jl`, run as code on the 2019 rule: today
166 purchaser-use cells of `B`, `C19` and `D` are pruned (258 mio EUR), as in
MO-01's evidence. On a 2019 table with `B`, `C19` and `D` split into energy
products as in Thomas Nyvang's scheme (residual in `_PX`): 914 of 1,247
energy-product cells (476 mio EUR, about 42 PJ), plus 101 `_PX` cells.

**Origin prices per GJ inside a buyer.** 551 buyer cells (energy product x
buyer) have both origins. Domestic over imported EUR/GJ: median 0.73, 10-90 %
0.27-4.1, extremes 0.01 and 342. Test, `C19`, 411 cells, inventories and
exports left out: the imported purchaser price rises 20 %, buyers move
between origins with CES elasticity 2 (as `ImportSubstitution.jl`), each
buyer's demand index held fixed. With PJ per origin at each origin's 2019
price per GJ: +32.8 PJ (+3.8 %), while 134 mio EUR moves from imported to
domestic. Largest cells: `iH50` `P19` +20.3 PJ (domestic 0.47, imported 10.36
EUR/GJ; 22.8 and 5,381 mio EUR), households `P14` +4.1 (9.29 / 27.97),
`iH51` `P15` +1.4 (0.11 / 14.38). With one price per GJ per buyer for both
origins, on the demand index: 0. Pooled 2019 prices: `iH50` `P19` 9.51,
households `P26` 33.48, `iD` `P26` 25.50 EUR/GJ.

**Closing a resident account with `R30`.** All 62 industries and households
supply `R30`; `ENV` takes all of it (1,295.8 PJ). `R30` share of an account's
supply: median 0.994, lowest `iA02` 0.025, `iC19` 0.055, `iB` 0.071, `iD`
0.152, `iE37_39` 0.299. Use minus supply per account in 2019: at most
0.0002 PJ; in 18 accounts above `max(1e-6, 1e-4 x R30)`. The refinery
`iC19` takes in 358.1 PJ and gives out 338.5 PJ of products and 19.5 PJ
`R30`; its domestic petrol `P14` sells at 15.55 EUR/GJ and fuel oil `P19` at
5.68 (domestic sales of `C19` products 4,144 mio EUR). If 100 mio EUR of
demand moves from petrol to fuel oil and its intake stays, it gives out
11.2 PJ more and `R30` falls to 8.4 PJ; at 200 mio EUR `R30` is negative.

Rise in an energy seller's priced output, in PJ, at which its `R30` turns
negative if all it takes in stays fixed (2019): `iB` 7.7 % (intake 356.9 PJ,
of which `N01` 334.2 and wood 0.5; priced output 331.5; `R30` 25.4), `iC19`
5.8 %, `iD` 17.9 % (unpriced intake: wind 58.1, solar 14.6, biomass 26.2,
hydro 0.06, wood 76.8, waste 8.8), `iE37_39` 42.7 % (waste 34.2). Natural
inputs sit in 33 resident cells; outside `iB`, `iD`, `iC19` they are farming
18.9, forestry 35.9 and under 1 PJ in each of 23 others.

**Product balance.** Supply equals use per energy product over all accounts
(boundary accounts included) to 0.0007 PJ in 2017-2019. `iB`'s supply of
`P13` (115.7 PJ) holds the 20.5 PJ it burns itself without money.

## Which money products hold energy — DK (checked 2026-11-30)

A check that the energy key can form its energy products from `B`, `C19` and
`D` alone, from three sides.

**Classification (CPA 2.1, the Czech Statistical Office's English list,
4-digit classes; http://apl2.czso.cz/iSMS/en/cisdet_prn.jsp?kodcis=6648).**
05.10 Hard coal, 05.20 Lignite (`B05`); 06.10 Crude petroleum, 06.20 Natural
gas, liquefied or in gaseous state (`B06`); 08.92 Peat (`B08`); 19.10 Coke oven
products, 19.20 Refined petroleum products (`C19`); 20.14 Other organic basic
chemicals, 20.59 Other chemical products n.e.c. (`C20`); 24.46 Processed
nuclear fuel; 02.20 Wood in the rough; 16.10 Wood, sawn and planed; 16.29
Other products of wood; 35.11-35.14 electricity, its transmission, distribution
and trade; 35.21 Manufactured gas; 35.22 Distribution services of gaseous fuels
through mains; 35.23 Trade services of gas through mains; 35.30 Steam and air
conditioning supply services (`D`). No title mentions biogas. The list stops
at 4 digits, so where coal briquettes, LPG, fuel wood, pellets and biodiesel
sit at 6 digits was not read; NACE places coal briquettes in 19.20.

- PEFA `P11` (secondary coal products: coke, coal briquettes) is therefore
  `C19`, not `B05`. DK 2019: 0.29 PJ in resident use, 0.71 PJ imported.
- Pure liquid biofuels are chemicals (`C20`), but buyers buy them blended into
  petrol and diesel (`C19`). DK 2019: 9.75 PJ of `P24`, 1.99 PJ imported.
- Peat (`B08`) and nuclear fuel are zero for Denmark; Denmark's `P09` is hard
  coal.

**DST-filerne 2020, buyers' energy money (households, industries, exports,
inventories), bn DKK.** 152.33 at basic prices, 208.56 at purchaser prices.

| Group | Basic | Purchaser | In Eurostat's tables |
|---|---:|---:|---|
| Products in the key | 116.18 | 170.04 | `B05`, `B06`, `C19`, `D` |
| Bunkers: ships 29.96, planes 0.96, trucks 0.25 | 31.17 | 31.17 | `C19` (oil products) |
| Wood pellets 3.20, firewood 1.17, straw 0.61 | 4.98 | 7.36 | CPA 01, 02, 16 |
| Heat pumps, renewables, waste, waste oil, wood waste | 0 | 0 | no money |

- DST-filerne price bunkers apart: ships' bunkers 62.1 DKK/GJ (8.3 EUR/GJ)
  against 49.3 DKK/GJ (6.6 EUR/GJ) for `other_oil`. The key prices `iH50`'s
  oil with `other_oil`; GRAS then meets `iH50`'s money.

**Eurostats energitabel, DK 2019, resident use.** Products with PJ: `P09`,
`P10`, `P11`, `P12`, `P13`, `P14`, `P15`, `P17`, `P18`, `P19`, `P20`, `P21`,
`P23`, `P24`, `P25`, `P26`, `P27`, waste `R28` and `R29`, and natural inputs
`N01`-`N06`. None of `P08`, `P16` or `P22`. Outside `B`, `C19` and `D`: wood
`P23`, 118.7 PJ in resident use and 66.3 PJ imported, whose money lies in
`A01`, `A02` and `C16`; waste and natural inputs carry no energy money.

## Archived task record — investment split / gap 3 (recorded 2026-08-07, archived 2026-08-27)

Moved here from `docs/eu_data_mapping.md` on 2026-08-27 to keep the live
working document near its size budget. The method is **locked**, so this is
reference rather than status. Nothing was changed in the move.

**Origin:** management discussion framed as a supply-table / use-table drawing.
Denmark publishes investment split by investing industry *and* asset type
(buildings / transport / other); no EU source publishes the equivalent. The
proposal was a small Julia script using Denmark as a prior, with the hope that
additional years would identify stable parameters. This record exists so the
task can be resumed cold.

### Correction to the gap-3 framing used elsewhere in this document

The mapping-table row for `io_invest_long_format.xlsx` and structural gap 3
both previously described the missing object as a full producing-industry ×
investing-industry matrix. **Verified 2026-08-07 that the model never uses
that joint table** (both places are now corrected). Evidence, read directly
from source:

- `read_data.py:305-311` drops the supplying dimension explicitly. The inline
  comment reads: `atm we do not care abt. "sender" of capital, just building
  qI_k_i`. It drops `row_l1`/`row_l2` and groups to `['k','i','year']`.
- `read_data.py:684` writes the result as `qI_k_i` with domain `[k,d,t]` —
  asset type × industry × year. No supplying dimension survives.
- `factor_demand.gms:64` closes the market on that object alone:
  `qD[k,t] =E= sum(i, qI_k_i[k,i,t])`.
- `input_output.gms:209-210` redistributes `qD[k,t]` across supplying
  industries via calibrated shares:
  `qY_i_d[i,d,t] =E= (1-rM[i,d,t]) * rYM[i,d,t] * qD[d,t]`.
- `read_data.py:87` and `read_data.py:204-210` map the IO columns
  `invest_build` / `invest_trans` / `invest_other` to demand codes `iB` /
  `iT` / `iM`.
- `input_output.sets.gms:10` declares `Set k[d<] "Capital types."` — capital
  types are demand components, so investment goods flow through the ordinary
  IO machinery rather than a dedicated matrix.

**Conclusion: GREU requires two margins, not the joint table.** Gap 3 is
materially smaller than previously recorded, and the full-matrix RAS described
in the old text is not needed. The only cross-margin condition is mutual
consistency: the column total of the IO investment column for type `k` must
equal `sum(i, qI_k_i[k,i,t])`.

### The two estimation problems

**1. Supply margin — which industries produce investment goods, by type.**
FIGARO gives a single `P51G` final-demand column broken down by supplying CPA
product (verified: DK 2020 `P51G` = 516.1 bn DKK, matching Danish
`invest_build + invest_trans + invest_other` to ≤0.1%, see
`reconcile_figaro_dk_2020.py:261-263`). This must be split three ways.

This is mostly a concordance problem, not an estimation problem: construction
products → `iB`, CPA C29-C30 → `iT`, machinery / ICT / intellectual property →
`iM`. Only genuinely ambiguous products need estimating. Do **not** treat it as
a free 64×3 estimation — the counting argument below shows that would not be
identified, and it does not need to be.

**2. Use margin — which industries buy investment goods, by type.**
For 13/27 countries (incl. DK and SE) this is `nama_10_a64_p5` P51G at A64
× asset — a concordance to GREU industries, not an estimation. DK 2020
3-type totals match `io_invest_long_format.xlsx` exactly (2026-08-18
pilot). For the other 14 countries the fallback is `nama_10_nfa_st` /
`nama_10_a64_p5` at A21, and that *is* a within-group disaggregation.
**Caveat (lookup 2026-08-18):** three GREU industries do not nest in one
A21 section (`55560` → I,J,N,R,S,T; `71000` → J,M,N; `off` → O,P,Q,R), so
the `n_g` identification arithmetic below is not a partition.

**Probe 2026-08-17, confirmed against saved raw payloads 2026-08-18:**
`nama_10_a64_p5` publishes GFCF (`P51G`, current prices) by `asset10` **at
(near-)A64 industry detail** for 13/27 countries — AT, BG, CY, CZ, **DK**,
EL, FI, HU, LV, PT, RO, **SE**, SK all populate ≥55 A64 industries for the
three key asset groups (N11KG buildings, N1131G transport, N11MG machinery).
The remaining 14 publish A21-level cells. Stocks (`nama_10_nfa_st` net CRC):
all 27 have 2020 `N11N` + `N1131N`; 9/27 at A64 (AT, BG, CZ, DK, EL, FI, LV,
SE, SK). Sweden publishes **net only** (no gross). PIM is not needed.

**Asset concordance already exists for Denmark** at `read_data.py:89`, mapping
7 ESA asset codes to the 3 GREU groups:
`{'N11P':'iM', 'N1121':'iB', 'N1122_3':'iB', 'N1131':'iT', 'N115':'iM',
'N117':'iM', 'N111':'iB'}`. Per the comment block at `read_data.py:90-97`:
N11P = ICT equipment, other machinery, stocks and weapons systems;
N1122_3 = facilities; N1131 = means of transport; N115 = stock of animals;
N117 = intellectual rights; N111 = housing. These are standard ESA codes and
should carry over to any member state unchanged.

### Method lock (2026-08-20)

**Split B, not Martin's purpose whiteboard.** The Danish-prior job is the
**use** matrix: investing industry × asset type.
`qI_k_i` is amounts; `s[k,i]` is only the share intermediate. The unpublished
supplier × investor × asset ledger is still unpublished and still unused —
do not reconstruct it.

**Name:** cross-entropy matrix balancing with a Danish (or pooled) prior.
RAS / IPF is the special case of one year's row and column totals. The
actual constraints are industry totals `A[i,t]` plus **group × asset**
cells `C[g,k,t]` (aggregation of several GREU industries), which is
margins-plus-aggregation, not textbook RAS on a delivery table.

EU-27 coverage was probed, not packaged: 13/27 have A64 × asset; 14/27
have A21. Only DK 2020 3-type totals are number-exact. Adopter interface
stays one `country = 'XX'` switch; A64 concordance vs A21+prior is inside
the loader.

### Identification — how many years are actually needed

Let `x[k,i,t]` be investment of type `k` by industry `i` in year `t`. Assume
time-invariant shares: `x[k,i,t] = s[k,i] * A[i,t]`, where `A[i,t]` is the
industry's total investment (known) and `sum_k s[k,i] = 1`.

Under this parameterization the industry totals are satisfied by construction
and place **no** constraint on the shares. The binding constraints are the
observed A21-group-by-asset cells from `nama_10_nfa_st`:
`C[g,k,t] = sum_{i in g} s[k,i] * A[i,t]`.

Within one A21 group `g` containing `n_g` GREU industries:

- free parameters: `2 * n_g` (three shares per industry, summing to one)
- independent constraints per year: 2 (three asset equations, one redundant
  because they sum to the known group total)
- therefore **years required ≈ `n_g`**

**Consequences.** Groups mapping to few GREU industries identify within a few
years. Groups mapping to many — manufacturing above all — will not identify
from time variation alone within the available annual national-accounts span,
and the Danish prior will continue to determine the answer there. The estimator
should report, per group, whether it is data-identified or prior-determined —
from a **rank / collinearity check** of the constraint Jacobian, not only
the `n_g` count. If two industries in a group move proportionally, extra
years add nothing and the estimator sits on the prior silently.

**Caveat that applies throughout:** identification requires the `A[i,t]` to
move *differently* across years within a group. If all industries in a group
grow near-proportionally, extra years add near-collinear equations that
contribute no information despite increasing the count. RAS **zeros stick**:
a Danish zero stays zero in every country unless it is seeded as a
Denmark-specific (not structural) zero.

### Recommended first deliverable — Denmark back-test

Two different tests; do not conflate them.

**A (first, cheap).** Denmark has the true industry × asset table for many
years. Withhold it, keep only the margins Denmark would have if it were an
ordinary member state (FIGARO `P51G` by product; an A21-by-asset table
aggregated from the Danish truth; industry investment totals), run the
estimator **with a Danish prior**, and compare to the withheld table.

This yields, with no new downloads and no dependency on other countries:

- whether the method recovers a known answer at all, and with what error
- how many years are needed in practice, per A21 group, against the `n_g` rule
- whether Danish asset shares are in fact stable over time — the precondition
  for Denmark being a defensible prior for anyone else
- which groups remain prior-determined (rank check, not assumed)

If Danish shares turn out to be unstable over time, the whole
Denmark-as-prior approach needs rethinking, and this test finds that out first
and cheaply. Back-test A mainly tests **share stability and A21 information
loss**. Recovering Denmark from a Danish prior is too easy as a donor test.

**B (follow-up, stricter).** Same coarsened Danish margins, but a
**non-Danish** prior (another A64 publisher, or a pooled 13-country prior).
That tests whether a donor structure travels. Open question 4.

Implement the estimator to run A; A is not a substitute for the method.

### Implementation notes

Default to **Python** (SciPy) unless colleagues sign off on Julia as a new
toolchain. There is currently no Julia anywhere in this repository — all
model/script files are `.gms` or Python. JuMP + Ipopt suits constrained
cross-entropy well but is a new dependency.

Method: RAS / biproportional fitting for the plain one-year margin case;
cross-entropy minimization against the Danish prior for the general case,
which handles multi-year pooling and lets the prior's weight be set
explicitly. Constraints are industry totals plus group × asset aggregation
cells.

The adopter still sets `country = 'XX'` (as in
`data/read_eurostat_data/read_all_data.py`). A64 mapping vs A21+prior is
internal to the loader, not two user-facing models.

### Codes and facts verified 2026-08-18

- **GFCF by asset type** is `nama_10_a64_p5` `P51G` (not `nama_10_a64`).
  EU-27 coverage: 13/27 A64 × the three GREU types; 14/27 A21. DK 2020
  3-type totals number-exact vs `io_invest_long_format.xlsx`. Year span
  typically 1995–2024 (DK 1975–2025, SE 1993–2024).
- **A21→GREU-57 lookup done.** Wholly-contained `n_g`: A=13, C=13, H=12,
  E=7, G=3, D=2, B=F=K=L=1; I,J,M,N,O,P,Q,R,S,T = 0 because three GREU
  industries span those sections (`55560`, `71000`, `off`). The
  identification arithmetic is not a partition. Manufacturing (C, n_g=13)
  still will not identify from time variation alone.

### Open questions for colleagues

1. Acceptance of Denmark-as-prior (already flagged as a method decision in the
   gap-3 text). Denmark is a **suspicious donor for vehicles** (registration
   tax / leasing can park vehicles in a rental industry rather than the using
   industry); buildings and other machinery travel better.
2. Whether time-invariant shares are defensible, or whether a smoothness
   penalty across years is the better assumption. Extra years add nothing
   without one of those.
3. Julia as a new repository dependency (Python/SciPy is the default until
   signed off).
4. Whether pooling across member states that publish finer investment detail
   could reduce or replace reliance on the Danish prior. Back-test B
   (non-Danish prior, recover DK) is the donor-transfer test.
5. How to report prior-determined groups in model output, so downstream users
   know which parts of the investment split are data and which are assumption.
   Identification should be a **rank/collinearity check per A21 group**, not
   only the `n_g` count.
6. RAS zeros stick: distinguish structural zeros from Denmark-specific zeros
   and seed the latter. Single `country = 'XX'` switch; no separate A64 vs
   A21 user path.
