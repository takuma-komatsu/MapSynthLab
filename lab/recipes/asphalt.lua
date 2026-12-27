-- Press the aggregate into a dark binder with smoother tar patches.
local road = mapsynth.gravel({
    seed = seed, density = 0.88, bed = 6,
    soil = {0.031, 0.035, 0.041},
    damp = {0.013, 0.016, 0.021},
    soil_roughness = 0.84, grit = 0.34
})

local tar = mapsynth.fbm(7, 5, 8)
local grain = mapsynth.fbm(29, 3)
road:relief(0.46)
road:tint({0.064, 0.075, 0.091}, 0.91)
road:deposit(grain, -1.6)
road:blend_color(tar, {0.038, 0.039, 0.044}, 0.85)
road:roughness(0.36, 0.79, tar)
road:deposit(tar, 1.1)

return road:bake(size)
