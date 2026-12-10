# Make physical energy follow the money for energy that has a price.
# A buyer's PJ follow its demand for each money product.
# Sellers deliver what buyers use, in shares that follow their sales.
# Energy without a price that an industry burns follows its production.
# All other energy stays in EnergyBalance.
module EnergyIOLink

using SquareModels
import ..DataUtils: fill_cells!, read_cells
import ..GrowthInflationAdjustment: GrowthAdjusted
import ..EnergyBalanceSettings: activity_balance_atol, energy_balance_data_dir, households
import ..EnergyBalance: account, energy_product, jqEUse_e_d, qESupply_e_d, qEUse_e_d, supply_e_d, use_e_d
import ..Emissions: fuel_g_e_d
import ..InputOutputSettings: product
import ..InputOutput: industry, output_p_i_t, purchaser_use_p_u_t, qPurchaserUse_p_u, qSupply_p_o, qY_p_i, use
import ..Production: qProd, topNest
import ..Settings: calibration_year
import ..model
import ..Time: t, t1, T
import ..Tags: ForecastConstant

# ============================================================================
# Read data
# ============================================================================
const link_file = joinpath(energy_balance_data_dir, "energy_io_link.csv")
const qEpj_e_p_u_data = read_cells(link_file, "qEpj_e_p_u")
const qEpjSupply_e_p_d_data = read_cells(link_file, "qEpjSupply_e_p_d")

# ============================================================================
# Indices
# ============================================================================
# The energy account books households, exports and inventories under its own names.
const use_account = Dict(:C => households, :X => :rest_of_world, :INV => :inventories)
buyer_account(u) = get(use_account, u, u)

at_t1(cells) = Set(Base.front(key) for (key, value) in cells if last(key) == calibration_year && value != 0)

# Buyers: energy product, money product and buyer with PJ in the calibration year.
const buyer_e_p_u = at_t1(qEpj_e_p_u_data)
const priced_use_e_d = Set((e, buyer_account(u)) for (e, _, u) in buyer_e_p_u)
const buyers_of = Dict(cell => [(p,u) for (e, p, u) in buyer_e_p_u if (e, buyer_account(u)) == cell] for cell in priced_use_e_d)

# Sellers: an industry, or the rest of the world for imports.
const seller_e_p_d = at_t1(qEpjSupply_e_p_d_data)
const seller_e_d = Set((e,d) for (e, _, d) in seller_e_p_d)
const sold_energy = sort(unique(e for (e, _) in seller_e_d))
const sellers_of = Dict(e => [d for (ee, d) in seller_e_d if ee == e] for e in sold_energy)
const products_sold = Dict(cell => [p for (e, p, d) in seller_e_p_d if (e,d) == cell] for cell in seller_e_d)

# Energy without a price that an industry burns: cells with CO2 from fuel and no money.
const unpriced_fuel_e_d = Set((e,d) for (_, e, d) in fuel_g_e_d if d in industry && (e,d) ∉ priced_use_e_d)

@assert all((p,u,calibration_year) in purchaser_use_p_u_t for (_, p, u) in buyer_e_p_u) "each buyer with PJ needs a money cell"
@assert all((p,d,calibration_year) in output_p_i_t for (_, p, d) in seller_e_p_d if d != :rest_of_world) "each domestic seller needs output"
@assert priced_use_e_d ∪ unpriced_fuel_e_d ⊆ use_e_d "each buyer needs a cell in the energy account"
@assert seller_e_d ⊆ supply_e_d "each seller needs a cell in the energy account"

# ============================================================================
# Variables
# ============================================================================
const EnergyIOLinkTag = Tag(:EnergyIOLink)

@variables model :: (EnergyIOLinkTag, GrowthAdjusted) begin
  qEpj_e_p_u[e=energy_product, p=product, u=use, t=t; (e,p,u) in buyer_e_p_u], "PJ of an energy product that a buyer gets in a money product."
  qEtot_e[e=sold_energy, t=t], "PJ of an energy product that sellers with money deliver."
end

@variables model :: EnergyIOLinkTag begin
  qEpj2qPurchaserUse_e_p_u[(e,p,u,t)=qEpj_e_p_u] :: ForecastConstant, "PJ per unit of the buyer's demand for the money product."
  uESupply_e_d[e=energy_product, d=account, t=t; (e,d) in seller_e_d] :: ForecastConstant, "A seller's PJ per unit of its sales in the calibration year."
  uEProd_e_d[e=energy_product, d=industry, t=t; (e,d) in unpriced_fuel_e_d] :: ForecastConstant, "Energy without a price per unit of the industry's production."
end

# ============================================================================
# Assign data
# ============================================================================
function assign_data!(db)
  fill_cells!(db, qEpj_e_p_u, qEpj_e_p_u_data)
  return nothing
end

# ============================================================================
# Residual tolerances
# ============================================================================
# The source rounds to 0.1 TJ, so what buyers use and what sellers deliver can differ by a few tenths of a TJ.
function set_residual_tolerances!(tolerances, rtolerances)
  for (e,d) in seller_e_d
    tolerances[qESupply_e_d[e,d,t1]] = activity_balance_atol
  end
  return nothing
end

# ============================================================================
# Equations
# ============================================================================
# A seller's sales of the money products that carry the energy: output for an industry, imports for the rest of the world.
sales(e, d, t) = d == :rest_of_world ?
  ∑(qSupply_p_o[p,:import,t] for p in products_sold[(e,d)]) :
  ∑(qY_p_i[p,d,t] for p in products_sold[(e,d)])

function define_equations()
  return @block model begin
    # A buyer's PJ follow its demand for the money product, at one price per GJ for both origins.
    qEpj_e_p_u[e=energy_product, p=product, u=use, t=t1:T; (e,p,u) in buyer_e_p_u],
    qEpj_e_p_u[e,p,u,t] == qEpj2qPurchaserUse_e_p_u[e,p,u,t] * qPurchaserUse_p_u[p,u,t]

    # The energy account's cell adds the money products that carry the energy.
    qEUse_e_d[e=energy_product, d=account, t=t1:T; (e,d) in priced_use_e_d],
    qEUse_e_d[e,d,t] == ∑(qEpj_e_p_u[e,p,u,t] for (p,u) in buyers_of[(e,d)]) + jqEUse_e_d[e,d,t]

    # Energy without a price that an industry burns follows its production.
    qEUse_e_d[e=energy_product, d=industry, t=t1:T; (e,d) in unpriced_fuel_e_d],
    qEUse_e_d[e,d,t] == uEProd_e_d[e,d,t] * qProd[topNest[d],d,t] + jqEUse_e_d[e,d,t]

    # Sellers with money deliver what all buyers use, less what others deliver without money.
    qEtot_e[e=sold_energy, t=t1:T],
    qEtot_e[e,t] == ∑(qEUse_e_d[e,d,t] for d in account if (e,d) in use_e_d)
                  - ∑(qESupply_e_d[e,d,t] for d in account if (e,d) in supply_e_d && (e,d) ∉ seller_e_d)

    # Each seller's share follows its sales at its PJ per unit of sales in the calibration year.
    qESupply_e_d[e=energy_product, d=account, t=t1:T; (e,d) in seller_e_d],
    qESupply_e_d[e,d,t] == qEtot_e[e,t] * uESupply_e_d[e,d,t] * sales(e, d, t) /
      ∑(uESupply_e_d[e,s,t] * sales(e, s, t) for s in sellers_of[e])

    # The shares add to one by construction; the test catches a seller outside the shares.
    @test_constraint("Sellers with money deliver what buyers use"; rtol = 1e-4, atol = 1e-3)
    qEtot_e[e=sold_energy, t=t1:T], qEtot_e[e,t] == ∑(qESupply_e_d[e,d,t] for d in sellers_of[e])
  end
end

# ============================================================================
# Calibration
# ============================================================================
function define_calibration(base=define_equations())
  block = copy(base)
  @endo_exo_swap! block begin
    qEpj2qPurchaserUse_e_p_u[:,:,:,t1], qEpj_e_p_u[:,:,:,t1]
    uEProd_e_d[:,:,t1], qEUse_e_d[(e,d,t) in keys(qEUse_e_d); (e,d) in unpriced_fuel_e_d && t == t1]
  end
  # The shares fix the weights only up to a common scale. In the calibration year each weight is
  # the seller's PJ per unit of sales, which sets the scale.
  return block + @block model begin
    uESupply_e_d[e=energy_product, d=account, t=t1; (e,d) in seller_e_d],
    uESupply_e_d[e,d,t] * sales(e, d, t) == qESupply_e_d[e,d,t]
  end
end

end # module EnergyIOLink