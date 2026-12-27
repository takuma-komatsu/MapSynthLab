-- A shallow timber imprint with air pockets in the cement.
local cast = mapsynth.bark({
    seed = seed, years = 9, knots = 5,
    width = 460, length = 1450, opening = 6,
    lean = 0.055, flakes = 0, ridge = 2, grit = 0.12
})

local grain = mapsynth.fbm(30, 3, 2)
local pores = mapsynth.fbm(26, 3)
local cure = mapsynth.fbm(4, 4, 6)
cast:tint({0.78, 0.79, 0.78}, 1)
cast:relief(0.26)
cast:blend_color(cure, {0.49, 0.46, 0.4}, 0.47)
cast:deposit(grain, -1.3)
cast:blend_color(grain, {0.22, 0.23, 0.24}, 0.38)
cast:deposit(pores, -1.8)
cast:blend_color(pores, {0.16, 0.17, 0.16}, 0.49)
cast:roughness(0.9, 0.8, pores)

return cast:bake(size)
