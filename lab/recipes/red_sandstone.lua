local mesa = mapsynth.rock({
    facets = 11, chips = 160,
    step = 18, joints = 4,
    erosion = 12, rounding = 24
})

local seams = mapsynth.fbm(2, 3, 24)
local iron = mapsynth.fbm(3, 5, 9)
mesa:tint({0.53, 0.108, 0.036}, 0.95)
mesa:blend_color(iron,
    {0.81, 0.3, 0.083}, 0.79)
mesa:blend_color(seams,
    {0.95, 0.59, 0.28}, 0.84)
mesa:deposit(seams, 11)
mesa:roughness(0.88, 0.8)

return mesa:bake(size)
