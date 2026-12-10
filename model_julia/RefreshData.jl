# Refresh checked-in Eurostat-sourced data.
#
# Each section is self-contained (include + refresh call), so it can be selected
# and sent to an interactive terminal on its own.

# ==============================================================================
# Common Eurostat industry and product resolution
# ==============================================================================
include(joinpath(@__DIR__, "modules", "IndustryResolutionData.jl"))

IndustryResolutionData.refresh_industry_resolution!()

# ==============================================================================
# Input-output data
# ==============================================================================
include(joinpath(@__DIR__, "modules", "InputOutputData.jl"))

InputOutputData.refresh_input_output_data!()

# ==============================================================================
# Intermediate-input data
# ==============================================================================
include(joinpath(@__DIR__, "modules", "IntermediatesData.jl"))

IntermediatesData.refresh_intermediates_data!()

# ==============================================================================
# Capital data
# ==============================================================================
include(joinpath(@__DIR__, "modules", "CapitalData.jl"))

CapitalData.refresh_capital_data!()

# ==============================================================================
# Gross value added data
# ==============================================================================
include(joinpath(@__DIR__, "modules", "GrossValueAddedData.jl"))

GrossValueAddedData.refresh_gross_value_added_data!()

# ==============================================================================
# Labor data
# ==============================================================================
include(joinpath(@__DIR__, "modules", "LaborData.jl"))

LaborData.refresh_labor_data!()

# ==============================================================================
# Sector accounts data
# ==============================================================================
include(joinpath(@__DIR__, "modules", "SectorAccountsData.jl"))

SectorAccountsData.refresh_sector_accounts_data!()

# ==============================================================================
# Government data
# ==============================================================================
include(joinpath(@__DIR__, "modules", "GovernmentData.jl"))

GovernmentData.refresh_government_data!()

# ============================================================================
# Cross-source data consistency diagnostics (read-only; before reconciliation)
# ============================================================================
include(joinpath(@__DIR__, "modules", "DataConsistencyTests.jl"))

DataConsistencyTests.run_all_tests()

# ============================================================================
# Reconcile detailed production taxes/subsidies before industry-sector shares
# ============================================================================
include(joinpath(@__DIR__, "modules", "TaxesData.jl"))

TaxesData.reconcile_net_production_taxes!()

# ============================================================================
# Industry-sector share data
# ============================================================================
include(joinpath(@__DIR__, "modules", "IndustrySectorsData.jl"))

IndustrySectorsData.refresh_industry_sector_shares!()

# ============================================================================
# Production and product tax tables
# ============================================================================
# TaxesData is included above for D29-D39 reconciliation. Rebuild the tax CSVs
# after industry-sector shares, which the production-tax allocation uses.
TaxesData.refresh_taxes_data!()

# ==============================================================================
# Physical energy account
# ==============================================================================
# Reads industry_resolution.csv through InputOutputSettings, so run the industry
# resolution section first.
include(joinpath(@__DIR__, "modules", "EnergyBalanceData.jl"))

EnergyBalanceData.refresh_energy_balance_data!()

# ==============================================================================
# Air emissions account
# ==============================================================================
# Reads industry_resolution.csv through InputOutputSettings, so run the industry
# resolution section first. It fetches its own burned fuel from PEFA, so it does
# not need the energy section.
include(joinpath(@__DIR__, "modules", "EmissionsData.jl"))

EmissionsData.refresh_emissions_data!()

# ==============================================================================
# Energy prices
# ==============================================================================
# Reads industry_resolution.csv through InputOutputSettings, so run the industry
# resolution section first.
include(joinpath(@__DIR__, "modules", "EnergyPrices", "EnergyPricesData.jl"))

EnergyPricesData.refresh_energy_prices_data!()

# ==============================================================================
# Energy key
# ==============================================================================
# Reads DST-filerne (energy_and_emissions.xlsx in data/energy_prices), which hold 2020 only.
include(joinpath(@__DIR__, "modules", "EnergyPrices", "EnergyKeyData.jl"))

EnergyKeyData.refresh_energy_key_data!()

# ==============================================================================
# Energy money and basic prices
# ==============================================================================
# Reads the energy key, the supply and use tables, the split of B and the energy
# account, so run the input-output, energy, energy price and energy key sections first.
include(joinpath(@__DIR__, "modules", "EnergyPrices", "EnergyMoneyData.jl"))

EnergyMoneyData.refresh_energy_money_data!()

# ==============================================================================
# Energy margins, taxes and purchaser prices
# ==============================================================================
# Reads the energy key, the energy money, the margin and net tax tables and the
# energy prices, so run the input-output, energy price, energy key and energy money
# sections first.
include(joinpath(@__DIR__, "modules", "EnergyPrices", "EnergyMarginsTaxesData.jl"))

EnergyMarginsTaxesData.refresh_energy_margins_taxes_data!()

# ==============================================================================
# Link between energy and the input-output table
# ==============================================================================
# Reads the energy money and the energy account, so run the energy and energy
# money sections first.
include(joinpath(@__DIR__, "modules", "EnergyIOLinkData.jl"))

EnergyIOLinkData.refresh_energy_io_link_data!()

