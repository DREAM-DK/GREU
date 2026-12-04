# Map the partial energy technology model to the CGE model.
# Use these mappings to link CGE prices and energy demand to the partial model.
module EnergyTechnologySettings

# CGE industry of each user in the partial model. 10030 is dairies, inside C10-12.
const linked_industry = Dict(:i10120 => :iC10_12)

const linked_product = Dict(
  :electricity => :D,
  :natural_gas_incl_biongas => :D,
  :biogas => :D,
  :coal_and_coke => :B,
  :diesel_for_transport => :C19,
  :other_oil_products => :C19,
)

# CGE capital type whose investment price drives the price of machinery in energy technologies.
const linked_capital = :equipment

# Share of each linked industry's energy price that follows the energy service price.
# The rest follows the CGE product prices. Placeholder until real data give the cost share.
const energy_service_share = Dict(:iC10_12 => 0.1)

end # module