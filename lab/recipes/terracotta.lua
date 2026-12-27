-- Smoky firing marks sit beneath a dry, unglazed surface.
local clay = mapsynth.sand({
    seed = seed, density = 0.019, bed = 7,
    soil = {0.44, 0.115, 0.046},
    damp = {0.19, 0.041, 0.013},
    soil_roughness = 0.9, grit = 0.21
})

local fire = mapsynth.fbm(3, 4, 5)
local smoke = mapsynth.fbm(6, 3, 3)
local pores = mapsynth.fbm(29, 3, 32)
clay:blend_color(fire, {0.89, 0.33, 0.121}, 0.81)
clay:blend_color(smoke, {0.33, 0.118, 0.067}, 0.59)
clay:roughness(0.66, 0.7, fire)
clay:deposit(pores, -2.2)
clay:blend_color(pores, {0.32, 0.064, 0.025}, 0.49)
clay:roughness(0.97, 0.87, pores)

return clay:bake(size)
