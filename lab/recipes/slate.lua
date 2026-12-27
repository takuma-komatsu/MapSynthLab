local slate = mapsynth.rock({
    facets = 8, chips = 25,
    step = 7, joints = 5,
    rounding = 3, erosion = 3
})

local rain = mapsynth.fbm(4, 6)
slate:tint({0.13, 0.21, 0.28}, 0.94)
slate:blend_color(rain,
    {0.025, 0.05, 0.08}, 0.94)
slate:roughness(0.12, 0.97, rain)
slate:relief(0.63)

return slate:bake(size)
