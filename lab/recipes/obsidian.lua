local glass = mapsynth.rock({
    facets = 16, chips = 0,
    step = 32, joints = 1,
    rounding = 1, erosion = 1
})

local smoke = mapsynth.fbm(5, 4, 2)
glass:tint({0.014, 0.009, 0.027}, 0.995)
glass:blend_color(smoke,
    {0.12, 0.074, 0.16}, 0.4)
glass:roughness(0.075, 0.98)
glass:relief(0.39)

return glass:bake(size)
