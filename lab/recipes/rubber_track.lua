-- Fine red granules, dark pores and smoother bands of wear.
local track = mapsynth.sand({
    seed = seed, density = 0.51, bed = 6,
    soil = {0.34, 0.042, 0.024},
    damp = {0.083, 0.011, 0.009},
    soil_roughness = 0.86, grit = 0.39
})

local pores = mapsynth.fbm(32, 3, 30)
local wear = mapsynth.fbm(2, 4, 8)
track:tint({0.59, 0.083, 0.046}, 0.91)
track:blend_color(pores, {0.18, 0.019, 0.018}, 0.71)
track:deposit(pores, -2.4)
track:relief(0.76)
track:roughness(0.55, 0.76, wear)
track:blend_color(wear, {0.65, 0.16, 0.092}, 0.46)

return track:bake(size)
