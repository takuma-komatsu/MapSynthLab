-- Lift the paint over rust blisters, then pit the exposed oxide.
local coat = mapsynth.sand({
    seed = seed, density = 0, bed = 3,
    soil = {0.66, 0.64, 0.52},
    damp = {0.35, 0.35, 0.31},
    soil_roughness = 0.43, grit = 0.1
})

local blisters = mapsynth.fbm(7, 2, 8)
local rust = mapsynth.fbm(7, 5, 8)
local pits = mapsynth.fbm(28, 3)
coat:deposit(blisters, 3.2)
coat:blend_color(blisters, {0.59, 0.26, 0.051}, 0.89)
coat:deposit(rust, -2.6)
coat:blend_color(rust, {0.26, 0.041, 0.012}, 0.99)
coat:roughness(0.93, 1, rust)
coat:deposit(pits, -0.74)
coat:blend_color(pits, {0.31, 0.17, 0.079}, 0.39)

return coat:bake(size)
