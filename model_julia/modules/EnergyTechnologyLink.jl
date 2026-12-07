# Link the energy technology model to the CGE model.
# Service demand follows the energy leaf of the linked industry. Energy prices follow the CGE
# purchaser price, split into the price before tax and the tax wedge as in the CGE model, and the
# machine price follows the CGE investment price. The energy leaf includes the machine cost of the
# energy services, and the machines are the part of the capital stock whose user cost equals that
# machine cost. The industry buys the fuels of its energy services as the energy technology model
# chooses them, and the rest of its energy input in fixed product shares.
# The mappings are in EnergyTechnologySettings.jl.
module EnergyTechnologyLink

using SquareModels
import ..EnergyTechnologySettings: linked_capital, linked_industry, linked_product
import ..EnergyTechnology: energy, energy_es_e_d, pEBase_es_e_d, pEMarg_es_e_d, pTK_d, qES_es_d, qESE_es_e_d, service, service_es_d, tqE_es_e_d, user, vESK_es_d
import ..InputOutputSettings: origin, product
import ..InputOutput: pMarginBundle_u, pPurchaserUse_p_u, pSupply_p_o, rMarginRate, rOriginShare
import ..Intermediates: pM_m_i, qM_m_i, rIntermediateProductShare
import ..Production: intermediate_product_m_i, pProd, qProd
import ..Capital: pI_k, pK_k_i, qK_k_i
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

# Energy products that each linked industry buys, and those that its energy services use.
energy_products(i) = sort([p for (p,m,ii) in intermediate_product_m_i if m == :energy && ii == i])
const energy_product_p_i = Set((p,i) for i in linked_cge_industry for p in energy_products(i))
const service_product_p_i = Set((linked_product[e], linked_industry[d]) for (es,e,d) in linked_es_e_d)
@assert service_product_p_i ⊆ energy_product_p_i "The energy services use a product that the linked industry does not buy"

# Machine cost of an industry's energy services.
machine_cost(i, t) = sum(vESK_es_d[es,d,t] for (es,d) in services_of(i))

# CGE purchaser price before product taxes and VAT: supply price plus trade margins, by origin.
function price_before_tax(p, u, t)
  margin = (p,u,t) in keys(rMarginRate) ? rMarginRate[p,u,t] * pMarginBundle_u[u,t] : 0.0
  return sum(rOriginShare[p,u,o,t] * (pSupply_p_o[p,o,t] + margin) for o in origin if (p,u,o,t) in keys(rOriginShare))
end

# ============================================================================
# Variables
# ============================================================================
const EnergyTechnologyLinkTag = Tag(:EnergyTechnologyLink)

@variables model :: EnergyTechnologyLinkTag begin
  qES2qProd_es_d[es=service, d=user, t=t; (es,d) in service_es_d] :: ForecastConstant,
    "Energy service demand per unit of the energy leaf of the linked CGE industry."
  pE2pPurchaser_es_e_d[es=service, e=energy, d=user, t=t; (es,e,d) in linked_es_e_d] :: ForecastConstant,
    "Energy price per PJ per unit of the CGE purchaser price of the linked product."
  pTK2pI_d[d=user, t=t] :: ForecastConstant, "Machine price per unit of the CGE investment price of the linked capital type."
  uFuelRest_i[i=linked_cge_industry, t=t] :: ForecastConstant,
    "Energy input outside the energy services per unit of the energy leaf."
  rRestShare_p_i[p=product, i=linked_cge_industry, t=t; (p,i) in energy_product_p_i] :: ForecastConstant,
    "Product share of the energy input outside the energy services."
end

@variables model :: (EnergyTechnologyLinkTag, GrowthAdjusted) begin
  qKEnergyTech_k_i[k=[linked_capital], i=linked_cge_industry, t=t],
    "Machine stock of the energy technologies: the capital whose user cost equals their machine cost."
  qMRest_i[i=linked_cge_industry, t=t], "Energy input outside the energy services."
  qMEnergyTech_p_i[p=product, i=linked_cge_industry, t=t; (p,i) in service_product_p_i],
    "Energy input of the energy services by product, at base-year purchaser prices."
end

# Energy input of the energy services in product p (zero for products they do not use).
service_input(p, i, t) = (p,i) in service_product_p_i ? qMEnergyTech_p_i[p,i,t] : 0.0

# ============================================================================
# Assign data
# ============================================================================
function assign_data!(db)
  # Base-year solution of the energy technology model, solved on its own from the data
  # (as Louis's pre-model). The links use it as data in the base year, so the CGE
  # calibration does not have to solve the energy technology model at the same time.
  base = copy(db)
  EnergyTechnology.set_starting_values!(base)
  for (es,d) in service_es_d
    db[vESK_es_d[es,d,tBase]] = base[vESK_es_d[es,d,tBase]]
  end
  for (es,e,d) in energy_es_e_d
    db[qESE_es_e_d[es,e,d,tBase]] = base[qESE_es_e_d[es,e,d,tBase]]
  end

  # The price data include taxes. For linked energy they set the marginal price in the base
  # year, and the link splits it into price before tax and tax as in the CGE model.
  for (es,e,d) in linked_es_e_d
    db[pEMarg_es_e_d[es,e,d,tBase]] = db[pEBase_es_e_d[es,e,d,tBase]] + db[tqE_es_e_d[es,e,d,tBase]]
    db[pEBase_es_e_d[es,e,d,tBase]] = nothing
    db[tqE_es_e_d[es,e,d,tBase]] = nothing
  end
  return nothing
end

# ============================================================================
# Residual tolerances
# ============================================================================
# The base-year solution uses this year's running costs only, while the model also discounts
# the running costs of later years. The gap in the base year is about 0.03% of machine cost;
# fuels on the steep part of the technology choice, such as diesel, move up to about 0.5%.
function set_residual_tolerances!(tolerances, rtolerances)
  for (es,d) in service_es_d
    rtolerances[vESK_es_d[es,d,tBase]] = 1e-3
  end
  for (es,e,d) in energy_es_e_d
    rtolerances[qESE_es_e_d[es,e,d,tBase]] = 1e-2
  end
  return nothing
end

# ============================================================================
# Starting values
# ============================================================================
function set_starting_values!(start_values)
  set_missing!(var, value) = isnothing(start_values[var]) && (start_values[var] = value)
  for i in linked_cge_industry, year in t
    set_missing!(qKEnergyTech_k_i[linked_capital,i,year], 0.0)
    set_missing!(qMRest_i[i,year], something(start_values[qM_m_i[:energy,i,year]], 1.0))
  end
  for (p,i) in service_product_p_i, year in t
    set_missing!(qMEnergyTech_p_i[p,i,year], 0.0)
  end
  return nothing
end

# ============================================================================
# Equations
# ============================================================================
function define_equations()
  return @block model begin
    qES_es_d[es=service, d=user, t=t1:T; (es,d) in service_es_d],
    qES_es_d[es,d,t] == qES2qProd_es_d[es,d,t] * qProd[:energy,linked_industry[d],t]

    # Energy price before tax and tax per PJ, split as the CGE purchaser price of the linked product.
    pEBase_es_e_d[es=service, e=energy, d=user, t=t1:T; (es,e,d) in linked_es_e_d],
    pEBase_es_e_d[es,e,d,t] ==
      pE2pPurchaser_es_e_d[es,e,d,t] * price_before_tax(linked_product[e], linked_industry[d], t)

    tqE_es_e_d[es=service, e=energy, d=user, t=t1:T; (es,e,d) in linked_es_e_d],
    tqE_es_e_d[es,e,d,t] == pE2pPurchaser_es_e_d[es,e,d,t] * (
      pPurchaserUse_p_u[linked_product[e],linked_industry[d],t]
      - price_before_tax(linked_product[e], linked_industry[d], t))

    pTK_d[d=user, t=t1:T],
    pTK_d[d,t] == pTK2pI_d[d,t] * pI_k[linked_capital,t]

    # Fuels of the energy services as CGE products. The value equals their fuel cost.
    qMEnergyTech_p_i[p=product, i=linked_cge_industry, t=t1:T; (p,i) in service_product_p_i],
    qMEnergyTech_p_i[p,i,t] == sum(
      qESE_es_e_d[es,e,d,t] * pE2pPurchaser_es_e_d[es,e,d,t]
      for (es,e,d) in linked_es_e_d if linked_product[e] == p && linked_industry[d] == i)

    # The rest of the energy input is a fixed share of the energy leaf.
    qMRest_i[i=linked_cge_industry, t=t1:T],
    qMRest_i[i,t] == uFuelRest_i[i,t] * qProd[:energy,i,t]

    # Energy input: the fuels of the energy services plus the rest. Replaces the equation in Intermediates.
    qM_m_i[m=[:energy], i=linked_cge_industry, t=t1:T] :: Override,
    qM_m_i[m,i,t] == qMRest_i[i,t] + sum(service_input(p, i, t) for p in energy_products(i))

    # Product shares follow from the fuels of the energy services and the fixed shares of the rest.
    # Replaces the CES shares in EnergyMarkets.
    # Not in the base year, where the data set the shares (see the calibration).
    rIntermediateProductShare[p=product, m=[:energy], i=linked_cge_industry, t=t1:T; (p,i) in energy_product_p_i && t != tBase] :: Override,
    rIntermediateProductShare[p,m,i,t] * qM_m_i[m,i,t] == rRestShare_p_i[p,i,t] * qMRest_i[i,t] + service_input(p, i, t)

    # Energy leaf in production: fuel purchases plus the machine cost of the energy services.
    # Replaces the equation in Intermediates.
    pProd[m=[:energy], i=linked_cge_industry, t=t1:T] :: Override,
    pProd[m,i,t] * qProd[m,i,t] == pM_m_i[m,i,t] * qM_m_i[m,i,t] + machine_cost(i, t)

    # Machine stock: the capital whose user cost equals the machine cost of the energy services.
    # Installed a year ahead, as all capital. The year before t1 comes from the baseline.
    qKEnergyTech_k_i[k=[linked_capital], i=linked_cge_industry, t=t1:(T-1)],
    qKEnergyTech_k_i[k,i,t] * pK_k_i[k,i,t+1] == fq * machine_cost(i, t+1)

    # Production uses the rest of the capital stock; the machines enter through the energy leaf.
    # Replaces the capital equation in Capital for this industry.
    pProd[k=[linked_capital], i=linked_cge_industry, t=t1:T] :: Override,
    qProd[k,i,t] == pK_k_i[k,i,tBase] * (qK_k_i[k,i,t-1] - qKEnergyTech_k_i[k,i,t-1]) / fq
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
    qES2qProd_es_d[es=service, d=user, t=t1; (es,d) in service_es_d],
      qES_es_d[es=service, d=user, t=t1; (es,d) in service_es_d]
    pTK2pI_d[d=user, t=t1], pTK_d[d=user, t=t1]
  end
  # Same swaps as in Intermediates and Capital, so the overrides replace their equations in t1 too.
  for i in linked_cge_industry
    @endo_exo_swap! block begin
      qProd[:energy,i,t1], qM_m_i[:energy,i,t1]
      qProd[linked_capital,i,t1], pProd[linked_capital,i,t1]
    end
  end
  return block + @block model begin
    # The price data set the energy price per unit of the CGE purchaser price in the base year.
    pE2pPurchaser_es_e_d[es=service, e=energy, d=user, t=t1; (es,e,d) in linked_es_e_d],
    pEMarg_es_e_d[es,e,d,t] == pE2pPurchaser_es_e_d[es,e,d,t] * pPurchaserUse_p_u[linked_product[e],linked_industry[d],t]

    # The data set the product shares in the base year, so the shares of the rest follow from them.
    rRestShare_p_i[p=product, i=linked_cge_industry, t=t1; (p,i) in energy_product_p_i],
    rIntermediateProductShare[p,:energy,i,t] * qM_m_i[:energy,i,t] == rRestShare_p_i[p,i,t] * qMRest_i[i,t] + service_input(p, i, t)

    # The energy leaf price is 1 in the base year, as for all leaves, so the leaf equals fuel
    # purchases plus machine cost. That sets the rest of the energy input per unit of the leaf.
    uFuelRest_i[i=linked_cge_industry, t=t1],
    uFuelRest_i[i,t] * (pM_m_i[:energy,i,t] * qM_m_i[:energy,i,t] + machine_cost(i, t)) == qMRest_i[i,t]

    # Machine stock installed the year before the base year.
    qKEnergyTech_k_i[k=[linked_capital], i=linked_cge_industry, t=t1-1],
    qKEnergyTech_k_i[k,i,t] * pK_k_i[k,i,t+1] == fq * machine_cost(i, t+1)
  end
end

end # module