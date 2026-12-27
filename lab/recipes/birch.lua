local birch = mapsynth.bark({
    years = 17, knots = 8,
    width = 360, length = 190,
    opening = 9, flakes = 4
})

local lenticels = mapsynth.fbm(6, 2, 32)
birch:weather(0.8)
birch:tint({0.99, 0.94, 0.84}, 0.97)
birch:blend_color(lenticels,
    {0.063, 0.046, 0.04}, 0.91)
birch:deposit(lenticels, -2)
birch:relief(0.6)

return birch:bake(size)
