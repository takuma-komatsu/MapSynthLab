-- Keep the knots and lay shallow saw marks across the grain.
local pine = mapsynth.bark({
    seed = seed, years = 5, knots = 8,
    width = 535, length = 420, opening = 4,
    lean = 0.08, flakes = 0, ridge = 1, grit = 0.08
})

local grain = mapsynth.fbm(19, 3, 2)
local saw = mapsynth.fbm(2, 2, 32)
local sap = mapsynth.fbm(6, 3, 2)
pine:tint({0.97, 0.69, 0.39}, 0.99)
pine:blend_color(sap, {0.87, 0.72, 0.46}, 0.79)
pine:blend_color(grain, {0.56, 0.285, 0.091}, 0.61)
pine:relief(0.34)
pine:deposit(saw, -0.93)
pine:blend_color(saw, {0.38, 0.27, 0.16}, 0.32)
pine:roughness(0.91, 0.9, saw)

return pine:bake(size)
