local beech = mapsynth.bark({
    years = 12, knots = 3,
    width = 480, length = 900,
    opening = 4, flakes = 0,
    ridge = 1, grit = 0.12
})

local haze = mapsynth.fbm(8, 5, 2)
beech:tint({0.53, 0.58, 0.59}, 0.87)
beech:blend_color(haze,
    {0.22, 0.27, 0.2}, 0.59)
beech:roughness(0.56, 0.71)
beech:relief(0.45)

return beech:bake(size)
