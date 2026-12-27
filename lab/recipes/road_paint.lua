-- Broken bands of yellow paint survive along the direction of travel.
local road = mapsynth.gravel({
    seed = seed, density = 0.4, bed = 9,
    soil = {0.087, 0.095, 0.11},
    damp = {0.032, 0.034, 0.039},
    soil_roughness = 0.85, grit = 0.23
})

local paint = mapsynth.fbm(4, 1, 1)
local chips = mapsynth.fbm(31, 4, 16)
road:weather(0.66)
road:relief(0.39)
road:blend_color(paint, {1, 0.47, 0.013}, 1)
road:blend_color(paint, {0.97, 0.56, 0.023}, 0.84)
road:deposit(paint, 1.8)
road:roughness(0.42, 0.9, paint)
road:blend_color(chips, {0.052, 0.053, 0.054}, 0.88)
road:deposit(chips, -1.1)

return road:bake(size)
