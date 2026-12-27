local wood = mapsynth.bark({
    years = 31, knots = 10,
    length = 1480, width = 212,
    lean = 0.19, opening = 13,
    ridge = 3, flakes = 0
})

local salt = mapsynth.fbm(23, 4, 3)
wood:weather(0.97)
wood:tint({0.52, 0.42, 0.33}, 0.72)
wood:blend_color(salt,
    {0.89, 0.84, 0.74}, 0.67)
wood:deposit(salt, -2)
wood:relief(0.85)

return wood:bake(size)
