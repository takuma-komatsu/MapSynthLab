-- Break up the reflection with fine dimples in blue enamel.
local coat = mapsynth.sand({
    seed = seed, density = 0, bed = 4,
    soil = {0.019, 0.068, 0.33},
    damp = {0.011, 0.041, 0.205},
    soil_roughness = 0.4, grit = 0.067
})

local peel = mapsynth.fbm(32, 3, 29)
local spray = mapsynth.fbm(8, 3, 6)
coat:relief(0.46)
coat:deposit(peel, -1.3)
coat:roughness(0.18, 0.96)
coat:roughness(0.32, 0.9, peel)
coat:blend_color(spray, {0.064, 0.21, 0.82}, 0.56)
coat:deposit(spray, 0.43)

return coat:bake(size)
