# Define intermediate use, CES product choice within each type, and production-tree links.
# Add production tax to the user cost and normalize its base-year price.
# Keep intermediate input spend before production tax for the accounts.
# Exclude capital, labor, and the main production CES nests.
module Intermediates

using SquareModels
import ..DataUtils: fill_cells!
import ..GrowthInflationAdjustment: GrowthAdjusted, InflationAdjusted, adjustment_factor
import ..InputOutput:
  industry,
  pPurchaserUse_p_u,
  qM_p_i,
  vPurchaserUse_p_u
import ..InputOutputSettings: product
import ..Production:
  parent, pProd, qProd, production_nesting,
  qM_p_m_i_data, qM_m_i_data, intermediate_product_m_i, intermediate_m_i
import ..ProductionSettings: intermediate_type
import ..model
import ..Time: t, t1, T, tBase
import ..Tags: ForecastConstant

# ============================================================================
# Indices
# ============================================================================
@assert intermediate_m_i == Set(
  (m, i)
  for m in intermediate_type, i in industry
  if haskey(parent, (m, i)) && !haskey(production_nesting[i], m)
) "Intermediate data and the industry nest maps must agree"

# ============================================================================
# Variables
# ============================================================================
const IntermediatesTag = Tag(:Intermediates)

@variables model :: (IntermediatesTag, GrowthAdjusted) begin
  qM_m_i[m=intermediate_type, i=industry, t=t; (m,i) in intermediate_m_i], "Intermediate input by type and industry."
  qM_p_m_i[p=product, m=intermediate_type, i=industry, t=t; (p,m,i) in intermediate_product_m_i], "Intermediate input by product, type, and industry."
end

@variables model :: (IntermediatesTag, InflationAdjusted) begin
  pM_m_i[(m,i,t)=qM_m_i], "User cost of intermediate input by type and industry."
  ntM_m_i[(m,i,t)=qM_m_i] :: ForecastConstant, "Production tax less subsidy per unit of intermediate input."
end

@variables model :: (IntermediatesTag, GrowthAdjusted, InflationAdjusted) begin
  vM_i[i=industry, t=t], "Intermediate input spend before production tax by industry."
end

@variables model :: IntermediatesTag begin
  uIntermediate_p_m_i[(p,m,i,t)=qM_p_m_i] :: ForecastConstant, "CES weight by product, intermediate type, and industry."
  eIntermediate_m_i[(m,i)=intermediate_m_i], "Elasticity between products in intermediate input m for industry i."
end

# ============================================================================
# Assign data
# ============================================================================
function assign_data!(db)
  fill_cells!(db, qM_m_i, qM_m_i_data)
  fill_cells!(db, qM_p_m_i, qM_p_m_i_data)
  db[eIntermediate_m_i] .= 0.9
  return nothing
end

# Base-year IO data retain inputs that the forecast production tree omits.
function set_residual_tolerances!(tolerances, rtolerances)
  for (p,i) in keys(qM_p_i[:,:,t1])
    (p,i,t1+1) in keys(qM_p_i) && continue
    tolerances[qM_p_i[p,i,t1]] = abs(sum(
      get(qM_p_m_i_data, (p,m,i,t1), 0.0) for m in intermediate_type
    )) / adjustment_factor(qM_p_i[p,i,t1], t1) + 1e-6
  end
  return nothing
end

# ============================================================================
# Starting values
# ============================================================================
function set_starting_values!(start_values)
  # Keep calibrated production quantities; seed only missing leaves.
  q_start = start_values[qProd[intermediate_type,:,:]]
  q_start .= ifelse.(isnothing.(q_start), start_values[qM_m_i][intermediate_type,:,:], q_start)
  start_values[ntM_m_i] .= 0
  return nothing
end

# ============================================================================
# Equations
# ============================================================================
function define_equations()
  return @block model begin
    qM_m_i[m=intermediate_type, i=industry, t=t1:T], qM_m_i[m,i,t] == qProd[m,i,t] / pM_m_i[m,i,tBase]

    qM_p_m_i[p=product, m=intermediate_type, i=industry, t=t1:T],
    qM_p_m_i[p,m,i,t] * pPurchaserUse_p_u[p,i,t]^eIntermediate_m_i[m,i] ==
      uIntermediate_p_m_i[p,m,i,t] * qM_m_i[m,i,t] * pM_m_i[m,i,t]^eIntermediate_m_i[m,i]

    qM_p_i[p=product, i=industry, t=t1:T], qM_p_i[p,i,t] == ∑(qM_p_m_i[p,m,i,t] for m in intermediate_type)

    pM_m_i[m=intermediate_type, i=industry, t=t1:T; (m,i) in intermediate_m_i],
    (pM_m_i[m,i,t] - ntM_m_i[m,i,t]) * qM_m_i[m,i,t] ==
      ∑(pPurchaserUse_p_u[p,i,t] * qM_p_m_i[p,m,i,t] for p in product if (p,m,i,t) in keys(qM_p_m_i))

    # IO accounts include base-year inputs that the forecast production tree omits.
    vM_i[i=industry, t=t1:T],
    vM_i[i,t] == ∑(vPurchaserUse_p_u[p,i,t] for p in product)

    pProd[m=intermediate_type, i=industry, t=t1:T],
    pProd[m,i,t] == pM_m_i[m,i,t] / pM_m_i[m,i,tBase]
  end
end

# ============================================================================
# Calibration
# ============================================================================
function define_calibration(base=define_equations())
  block = copy(base)

  @endo_exo_swap! block begin
    qProd[intermediate_type,:,t1], qM_m_i[:,:,t1]
    uIntermediate_p_m_i[:,:,:,t1], qM_p_m_i[:,:,:,t1]
  end

  return block
end
end # module
