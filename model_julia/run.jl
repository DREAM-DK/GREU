# 


# Get the data.
# You need to do this only once, and again only when you change the data.
include("RefreshData.jl")
# I bunden af refreshData.jlkøres tre filer som danner nye energiprodukter som skal tænkes som en dekomponering af B, C19 og D.

# Output som viser de nye energiprodukter.
include("reports/output_SupplyUse_NewEnergy.jl")
include("reports/output_EnergyMarginsTaxes.jl")


# Her skal serier, som indeholder produkter omdefineres, så de indeholder de nye energiprodukter i stedet for B, C19 og D.
include("integratingNewEnergyProducts.jl")





# Her køres modellen som normalt. Intet er ændret bortset fra, at de datafiler, som nu indlæses indeholder nye produkter.
include("Calibrate.jl")







# Øvrige output-tabeller
include("reports/output_FullSupplyUse.jl")
include("reports/output_EnergySupplyUse.jl")