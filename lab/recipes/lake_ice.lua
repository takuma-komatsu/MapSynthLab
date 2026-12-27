-- Keep the fracture lines while bringing adjacent plates level.
local ice = mapsynth.rock({
    seed = seed, facets = 24, chips = 0,
    step = 2, joints = 28, rounding = 4,
    erosion = 0.5, grit = 0.025
})

local haze = mapsynth.fbm(2, 4, 3)
local frost = mapsynth.fbm(23, 3, 27)
ice:relief(0.42)
ice:tint({0.078, 0.24, 0.36}, 0.98)
ice:roughness(0.105, 0.99)
ice:blend_color(haze, {0.21, 0.39, 0.59}, 0.39)
ice:blend_color(frost, {0.64, 0.85, 0.91}, 0.075)
ice:roughness(0.42, 0.81, frost)
ice:deposit(frost, 0.6)

return ice:bake(size)
