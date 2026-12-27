-- Preserve bare, rough timber between raised islands of blue paint.
local wood = mapsynth.bark({
    seed = seed, years = 25, knots = 4,
    width = 225, length = 790, opening = 13,
    lean = 0.13, flakes = 1.5, shards = 1,
    ridge = 2.5, grit = 0.12
})

local paint = mapsynth.fbm(8, 5, 4)
local wear = mapsynth.fbm(31, 3, 7)
wood:tint({0.75, 0.43, 0.19}, 0.91)
wood:relief(0.63)
wood:blend_color(paint, {0.025, 0.26, 0.57}, 0.99)
wood:deposit(paint, 1.6)
wood:roughness(0.29, 0.92, paint)
wood:blend_color(wear, {0.75, 0.61, 0.37}, 0.39)
wood:deposit(wear, -0.91)
wood:roughness(0.86, 0.8, wear)

return wood:bake(size)
