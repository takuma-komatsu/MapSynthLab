-- Raise soft, broken cushions over damp, hairline-cracked mortar.
local mortar = mapsynth.rock({
    seed = seed, facets = 25, chips = 340,
    step = 0.6, joints = 4, rounding = 2,
    erosion = 9, grit = 0.27
})

local damp = mapsynth.fbm(5, 2, 3)
local moss = mapsynth.fbm(5, 5, 3)
local buds = mapsynth.fbm(23, 3)
mortar:tint({0.61, 0.59, 0.51}, 0.97)
mortar:relief(0.57)
mortar:blend_color(damp, {0.092, 0.123, 0.072}, 0.94)
mortar:roughness(0.41, 0.93, damp)
mortar:blend_color(moss, {0.12, 0.33, 0.032}, 0.97)
mortar:deposit(moss, 12)
mortar:roughness(0.94, 1, moss)
mortar:deposit(buds, 2.7)

return mortar:bake(size)
