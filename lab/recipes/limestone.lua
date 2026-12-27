local chalk = mapsynth.rock({
    facets = 4, chips = 980,
    rounding = 39, joints = 7,
    step = 27, erosion = 36, grit = 0.32
})

local runoff = mapsynth.fbm(26, 4, 2)
chalk:weather(0.84)
chalk:tint({0.95, 0.89, 0.74}, 0.94)
chalk:blend_color(runoff,
    {0.39, 0.37, 0.24}, 0.52)
chalk:deposit(runoff, -8)
chalk:roughness(0.96, 0.72)

return chalk:bake(size)
