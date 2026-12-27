-- Low relief leaves the dark grain visible under a satin sheen.
local wood = mapsynth.bark({
    seed = seed, years = 3, knots = 2,
    width = 575, length = 680, opening = 4,
    lean = 0.22, flakes = 0, ridge = 0.6
})

local heart = mapsynth.fbm(7, 3, 2)
local grain = mapsynth.fbm(28, 2, 3)
local oil = mapsynth.fbm(12, 3, 4)
wood:tint({0.43, 0.167, 0.067}, 0.94)
wood:blend_color(heart, {0.158, 0.049, 0.029}, 0.96)
wood:blend_color(grain, {0.46, 0.206, 0.092}, 0.62)
wood:relief(0.1)
wood:deposit(grain, -0.26)
wood:roughness(0.37, 0.98)
wood:roughness(0.2, 0.84, oil)

return wood:bake(size)
