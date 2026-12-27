local cedar = mapsynth.bark({
    years = 37, knots = 1,
    width = 89, length = 1640,
    lean = 0.04, ridge = 6,
    opening = 23, flakes = 0.3
})

local fibres = mapsynth.fbm(32, 3, 2)
cedar:tint({0.55, 0.104, 0.03}, 0.72)
cedar:blend_color(fibres,
    {0.82, 0.34, 0.09}, 0.65)
cedar:deposit(fibres, 2)
cedar:roughness(0.79, 0.5)

return cedar:bake(size)
