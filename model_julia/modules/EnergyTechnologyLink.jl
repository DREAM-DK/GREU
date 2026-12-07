# Link the energy technology model to the CGE model.
# Service demand, energy prices before tax and the capital cost follow their CGE counterparts.
# The energy price of each linked industry follows the energy service price in part.
# The mappings and that share are in EnergyTechnologySettings.jl.
module EnergyTechnologyLink

using SquareModels
import ..EnergyTechnologySettings: energy_service_share, linked_capital, linked_industry, linked_product
import ..EnergyTechnology: energy, energy_es_e_d, pEBase_es_e_d, pTK_d, qES_es_d, qESK_es_d, service, service_es_d, user, vES_es_d, vESK_es_d
import ..InputOutput: pPurchaserUse_p_u
import ..InputOutputSettings: product
import ..Intermediates: ntM_m_i, pM_m_i, qM_m_i, rIntermediateProductShare
import ..Production: pProd, qProd
import ..Capital: pI_k, pK_k_i, qIEnergyTech_k_i, qK_k_i
import ..EnergyTechnology
import ..GrowthInflationAdjustment: GrowthAdjusted, fq
import ..model
import ..Time: t, t1, T, tBase
import ..Tags: ForecastConstant, Override
import ..@block

# ============================================================================
# Indices
# ============================================================================
# Energy inputs with a CGE product. The others keep their data price.
const linked_es_e_d = Set((es,e,d) for (es,e,d) in energy_es_e_d if haskey(linked_product, e))

# CGE industries with energy services, and the services of each.
const linked_cge_industry = sort(unique(linked_industry[d] for (_,d) in service_es_d))
services_of(i) = [(es,d) for (es,d) in service_es_d if linked_industry[d] == i]

# ============================================================================
# Variables
# ============================================================================
const EnergyTechnologyLinkTag = Tag(:EnergyTechnologyLink)

@variables model :: EnergyTechnologyLinkTag begin
  qES2qM_es_d[es=service, d=user, t=t; (es,d) in service_es_d] :: ForecastConstant,
    "Energy service demand per unit of energy input in the linked CGE industry."
  pEBase2pPurchaser_es_e_d[es=service, e=energy, d=user, t=t; (es,e,d) in linked_es_e_d] :: ForecastConstant,
    "Energy price before tax per unit of the CGE purchaser price of the linked product."
  pTK2pI_d[d=user, t=t] :: ForecastConstant, "Machine price per unit of the CGE investment price of the linked capital type."
  rEnergyServiceShare_i[i=linked_cge_industry], "Share of the industry's energy price that follows the energy service price."
  uFuel2Energy_i[i=linked_cge_industry, t=t] :: ForecastConstant, "Fuel purchases per unit of the energy leaf in production."
  rKEnergyTech_k_i[k=[linked_capital], i=linked_cge_industry], "Share of the capital stock in the data that is energy-technology machinery."
end

@variables model :: (EnergyTechnologyLinkTag, GrowthAdjusted) begin
  qKData_k_i[k=[linked_capital], i=linked_cge_industry, t=(tBase-1):tBase], "Capital stock in the data, before the carve-out."
end

# ============================================================================
# Assign data
# ============================================================================
function assign_data!(db)
  for i in linked_cge_industry
    db[rEnergyServiceShare_i[i]] = energy_service_share[i]
    # Keep the capital data, and free the stock in the two data years that calibration splits (carve-out).
    # TEST: carve-out (#8) switched off. Remove the # on the two lines below afterwards.
    for year in (tBase-1):tBase
      # db[qKData_k_i[linked_capital,i,year]] = db[qK_k_i[linked_capital,i,year]]
      # db[qK_k_i[linked_capital,i,year]] = nothing
    end
  end

  # Base-year solution of the energy technology model, solved on its own from the data
  # (as Louis's pre-model). The links use it as data in the base year, so the CGE
  # calibration does not have to solve the energy technology model at the same time.
  base = copy(db)
  EnergyTechnology.set_starting_values!(base)
  for (es,d) in service_es_d
    db[vESK_es_d[es,d,tBase]] = base[vESK_es_d[es,d,tBase]]
  end
  for i in linked_cge_industry
    db[qIEnergyTech_k_i[linked_capital,i,tBase]] = sum(
      base[qESK_es_d[es,d,tBase]] * db[pTK_d[d,tBase]] / db[pI_k[linked_capital,tBase]]
      for (es,d) in services_of(i))
  end
  return nothing
end

# ============================================================================
# Residual tolerances
# ============================================================================
# The base-year solution uses this year's running costs only, while the model also discounts
# the running costs of later years. The gap in the base year is about 0.03%.
function set_residual_tolerances!(tolerances, rtolerances)
  for (es,d) in service_es_d
    rtolerances[vESK_es_d[es,d,tBase]] = 1e-3
  end
  for i in linked_cge_industry
    rtolerances[qIEnergyTech_k_i[linked_capital,i,tBase]] = 1e-3
  end
  return nothing
end

# ============================================================================
# Starting values
# ============================================================================
function set_starting_values!(start_values)
  k = linked_capital
  for i in linked_cge_industry
    isnothing(start_values[rKEnergyTech_k_i[k,i]]) && (start_values[rKEnergyTech_k_i[k,i]] = 0.0)
    for year in (tBase-1):tBase
      isnothing(start_values[qK_k_i[k,i,year]]) && (start_values[qK_k_i[k,i,year]] = start_values[qKData_k_i[k,i,year]])
    end
    isnothing(start_values[qProd[k,i,tBase]]) && (start_values[qProd[k,i,tBase]] = start_values[qKData_k_i[k,i,tBase-1]])
  end
  return nothing
end

# ============================================================================
# Equations
# ============================================================================
function define_equations()
  # CGE price of the energy input from product prices, as in Intermediates.
  product_price(i, t) = ∑(rIntermediateProductShare[p,:energy,i,t] * pPurchaserUse_p_u[p,i,t] for p in product)

  # Fuel cost of an energy service. Machine cost reaches the CGE model through the energy leaf instead.
  fuel_cost(es, d, t) = vES_es_d[es,d,t] - vESK_es_d[es,d,t]

  # Fuel price of the energy services relative to the base year, weighted by base-year fuel cost.
  # Exactly 1 in the base year. Written as a number there, so the solver does not see a link to the
  # energy technology model in the base year.
  service_price_index(i, t) = t == tBase ? 1.0 :
    ∑(fuel_cost(es,d,tBase) * (fuel_cost(es,d,t) / qES_es_d[es,d,t]) / (fuel_cost(es,d,tBase) / qES_es_d[es,d,tBase])
      for (es,d) in services_of(i)) /
    ∑(fuel_cost(es,d,tBase) for (es,d) in services_of(i))

  # Machine cost of the industry's energy services.
  machine_cost(i, t) = ∑(vESK_es_d[es,d,t] for (es,d) in services_of(i))

  return @block model begin
    qES_es_d[es=service, d=user, t=t1:T; (es,d) in service_es_d],
    qES_es_d[es,d,t] == qES2qM_es_d[es,d,t] * qM_m_i[:energy,linked_industry[d],t]

    pEBase_es_e_d[es=service, e=energy, d=user, t=t1:T; (es,e,d) in linked_es_e_d],
    pEBase_es_e_d[es,e,d,t] ==
      pEBase2pPurchaser_es_e_d[es,e,d,t] * pPurchaserUse_p_u[linked_product[e],linked_industry[d],t]

    pTK_d[d=user, t=t1:T],
    pTK_d[d,t] == pTK2pI_d[d,t] * pI_k[linked_capital,t]

    # Replaces the energy price in Intermediates. A share of it follows the energy service price,
    # scaled to the CGE price in the base year. The equation equals the original in the base year.
    pM_m_i[m=[:energy], i=linked_cge_industry, t=t1:T] :: Override,
    pM_m_i[m,i,t] ==
      (1 - rEnergyServiceShare_i[i]) * product_price(i, t)
      + rEnergyServiceShare_i[i] * product_price(i, tBase) * service_price_index(i, t)
      + ntM_m_i[m,i,t]

    # Energy leaf in production: fuel purchases plus the machine cost of the energy services.
    # Fuel purchases are a fixed share of the leaf. These replace the equations in Intermediates.
    qM_m_i[m=[:energy], i=linked_cge_industry, t=t1:T] :: Override,
    qM_m_i[m,i,t] == uFuel2Energy_i[i,t] * qProd[m,i,t] / pM_m_i[m,i,tBase]

    pProd[m=[:energy], i=linked_cge_industry, t=t1:T] :: Override,
    pProd[m,i,t] * qProd[m,i,t] == pM_m_i[m,i,t] * qM_m_i[m,i,t] + machine_cost(i, t)

    # Machines are investment in the linked capital type, valued at its investment price.
    qIEnergyTech_k_i[k=[linked_capital], i=linked_cge_industry, t=t1:T],
    qIEnergyTech_k_i[k,i,t] == ∑(qESK_es_d[es,d,t] * pTK2pI_d[d,t] for (es,d) in services_of(i))
  end
end

# ============================================================================
# Calibration
# ============================================================================
# The data set the partial model's levels in the calibration year. The ratios then stay
# constant, so the linked variables grow with their CGE counterparts.
function define_calibration(base=define_equations())
  block = copy(base)
  @endo_exo_swap! block begin
    qES2qM_es_d[es=service, d=user, t=t1; (es,d) in service_es_d],
      qES_es_d[es=service, d=user, t=t1; (es,d) in service_es_d]
    pEBase2pPurchaser_es_e_d[es=service, e=energy, d=user, t=t1; (es,e,d) in linked_es_e_d],
      pEBase_es_e_d[es=service, e=energy, d=user, t=t1; (es,e,d) in linked_es_e_d]
    pTK2pI_d[d=user, t=t1], pTK_d[d=user, t=t1]
    # Same swap as in Intermediates, so the energy leaf equations replace its equations in t1 too.
    qProd[[:energy], linked_cge_industry, t1], qM_m_i[[:energy], linked_cge_industry, t1]
  end

  # The energy leaf price is 1 in the base year, as for all leaves, so the leaf equals fuel purchases
  # plus machine cost. That sets the fuel share.
  return block + @block model begin
    uFuel2Energy_i[i=linked_cge_industry, t=t1],
    uFuel2Energy_i[i,t] * (pM_m_i[:energy,i,t] * qM_m_i[:energy,i,t] + sum(vESK_es_d[es,d,t] for (es,d) in services_of(i))) ==
      pM_m_i[:energy,i,tBase] * qM_m_i[:energy,i,t]

    # TEST: carve-out (#8) switched off. Restore afterwards.
    # rKEnergyTech_k_i[k=[linked_capital], i=linked_cge_industry],
    # rKEnergyTech_k_i[k,i] * pK_k_i[k,i,tBase] * qKData_k_i[k,i,tBase-1]/fq ==
    #   sum(vESK_es_d[es,d,tBase] for (es,d) in services_of(i))
    #
    # qK_k_i[k=[linked_capital], i=linked_cge_industry, t=(tBase-1):tBase],
    # qK_k_i[k,i,t] == (1 - rKEnergyTech_k_i[k,i]) * qKData_k_i[k,i,t]
  end
end

end # module