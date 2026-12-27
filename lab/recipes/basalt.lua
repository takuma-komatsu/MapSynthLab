local basalt = mapsynth.rock({
    facets = 5, chips = 85,
    step = 83, joints = 16,
    rounding = 2, erosion = 8
})

local frost = mapsynth.fbm(15, 4, 3)
basalt:tint({0.028, 0.041, 0.062}, 0.96)
basalt:blend_color(frost,
    {0.22, 0.25, 0.31}, 0.43)
basalt:roughness(0.62, 0.6)
basalt:relief(1.16)

return basalt:bake(size)
