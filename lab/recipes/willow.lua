local willow = mapsynth.bark({
    years = 80, knots = 11,
    width = 174, length = 734,
    lean = 1.03, ridge = 12,
    opening = 61, moss = 0.62
})

local wet = mapsynth.fbm(8, 5, 2)
willow:blend_color(wet,
    {0.05, 0.042, 0.018}, 0.77)
willow:roughness(0.26, 0.87, wet)
willow:weather(0.16)
willow:relief(1.26)

return willow:bake(size)
