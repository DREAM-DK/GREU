# 


# Get the data.
# You need to do this only once, and again only when you change the data.
include("RefreshData.jl")
# I bunden af refreshData.jlkøres tre filer som danner nye energiprodukter som skal tænkes som en dekomponering af B, C19 og D.

# Output som viser de nye energiprodukter.
include("output/output_SupplyUse_NewEnergy.jl")





# Her skal serier, som indeholder produkter omdefineres, så de indeholder de nye energiprodukter i stedet for B, C19 og D.
# Jeg er startet med at hente lidt data ind, men mest af alt, står der bare lidt om, hvad der skal ske i filen.
include("integratingNewEnergyProducts.jl")





# Her køres modellen som normalt. Intet er ændret bortset fra, at de datafiler, som nu indlæses indeholder nye produkter.
include("Calibrate.jl")







# Øvrige output-tabeller
include("output/output_FullSupplyUse.jl")
include("output/output_EnergySupplyUse.jl")