# Expand monetary energy products in the supply and use tables.
# Rewrite the product series below. 
#
# Source series. Each comes from its own Eurostat table:
#   qY_p_i                  supply.
#   qPurchaserUse_p_u_o     use by product, user, and origin.
#   qMarginBundle_p_u       margins carried on the product.
#   vntProduct_p_u          net product tax, in input_output_net_product_tax.csv.
#
# Series computed from the source series:
#   qPurchaserUse_p_u       sum of qPurchaserUse_p_u_o over origin.
#   qM_p_i                  industry columns of qPurchaserUse_p_u.
#   qC_p, qG_p, qI_p, qX_p  final-use columns of qPurchaserUse_p_u.
#   vtProduct_p_u, vsProduct_p_u
#                           gross tax and subsidy implied by vntProduct_p_u.
#   vtProduct_p_u_o, vsProduct_p_u_o, vntProduct_p_u_o
#                           those flows split by the origin shares in qPurchaserUse_p_u_o.
#   vntProduct_p_u          the same net tax written again in product_taxes.csv.
#   qM_p_m_i                industry use labelled energy or materials.
#   qI_p                    investment column of qPurchaserUse_p_u, also written in the fixed-investment file.
#   vI_p                    qI_p plus investment margins and net product taxes.
#   qI_p_k                  qI_p split across capital types.
#   qM_m_i, qI_k, pI_k      no product index. Totals of qM_p_m_i and qI_p_k.

# qMarginService_s_u_o and the derived qMarginService_s_u are left out.
# B, C19, and D have no cells in that series.
# Include both when the split covers a product in G or H.

include(joinpath(@__DIR__, "DataUtils.jl"))
include(joinpath(@__DIR__, "modules", "InputOutputSettings.jl"))
include(joinpath(@__DIR__, "modules", "EnergyBalanceSettings.jl"))
isdefined(@__MODULE__, :Settings) || include(joinpath(@__DIR__, "Settings.jl"))

import JuMP
import SquareModels: @block, @variables, ModelDictionary

import .DataUtils: fill_cells!, read_cells
import .InputOutputSettings: input_output_data_dir
import .EnergyBalanceSettings: energy_balance_data_dir, households
import .Settings: calibration_year

# ============================================================================
# Source series
# ============================================================================

const supply_file = joinpath(input_output_data_dir, "input_output_supply.csv")
const purchaser_use_file = joinpath(input_output_data_dir, "input_output_purchaser_use.csv")
const margin_file = joinpath(input_output_data_dir, "input_output_margins.csv")
const net_product_tax_file = joinpath(input_output_data_dir, "input_output_net_product_tax.csv")

const qY_p_i = read_cells(supply_file, "qY_p_i")
const qPurchaserUse_p_u_o = read_cells(purchaser_use_file, "qPurchaserUse_p_u_o")
const qMarginBundle_p_u = read_cells(margin_file, "qMarginBundle_p_u")
const vntProduct_p_u = read_cells(net_product_tax_file, "vntProduct_p_u")


# Nye produkter erstatter B, C19 og D (samme opdeling som i output_SupplyUse_NewEnergy.jl):
#   B   -> B_P08, B_P09 (fra B05), B_P12, B_P13 (fra B06), B_PX 
#   C19 -> C19_P11, C19_P14, ..., C19_P24, C19_PX
#   D   -> D_P10, D_P13, D_P25, D_P26, D_P27, D_PX


# ændring af indenlandsk supply: qY_p_i
# value i energy_money.csv med origin = domestic, side = supply
# B_PX defineres, så summen af de nye produkter summerer til B - og på samme måde for de andre produkter.


# ændring af indenlandsk use: qPurchaserUse_p_u_o - for origin: domestic
# value i energy_money.csv med origin = domestic, side = use


# ændring af udenlansk use (og dermed også udenlandsk supply, da import blot er summen af udenlandsk use): qPurchaserUse_p_u_o - for origin: foreign
# value i energy_money.csv med origin = import, side = use




# ændring af qMarginBundle_p_u
# energy_margins_taxes.csv summeret over de 3 komponenter ws_marg, ret_marg og mvs_marg
# Residualen ligges i X-produktet

# ændring af vntProduct_p_u
# energy_margins_taxes.csv summeret over de 6 skatte komponenter
# Residualen ligges i X-produktet
