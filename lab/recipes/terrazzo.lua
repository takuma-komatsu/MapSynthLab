-- Grind mixed chips flush with a dark, highly polished matrix.
local floor = mapsynth.gravel({
    seed = seed, density = 0.19, bed = 1,
    soil = {0.011, 0.014, 0.024},
    damp = {0.005, 0.006, 0.009},
    soil_roughness = 0.39, grit = 0.012
})

local cream = mapsynth.fbm(25, 2, 30)
local cool = mapsynth.fbm(14, 3, 19)
local polish = mapsynth.fbm(8, 3)
floor:weather(0.53)
floor:blend_color(cream, {0.96, 0.61, 0.28}, 0.12)
floor:blend_color(cool, {0.33, 0.66, 0.83}, 0.09)
floor:relief(0.027)
floor:roughness(0.18, 0.98)
floor:roughness(0.29, 0.72, polish)

return floor:bake(size)
