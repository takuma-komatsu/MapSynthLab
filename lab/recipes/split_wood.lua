-- Follow long, open splits with raised splinters of pale wood.
local timber = mapsynth.bark({
    seed = seed, years = 36, knots = 1,
    width = 65, length = 2100, opening = 27,
    lean = 0.07, flakes = 0, shards = 2.7,
    ridge = 9, grit = 0.13
})

local fibres = mapsynth.fbm(31, 3, 3)
local splits = mapsynth.fbm(12, 2, 2)
timber:tint({0.95, 0.61, 0.29}, 0.94)
timber:blend_color(fibres, {0.79, 0.58, 0.31}, 0.76)
timber:deposit(fibres, 3.6)
timber:blend_color(splits, {0.36, 0.16, 0.057}, 0.76)
timber:deposit(splits, -5)
timber:roughness(0.92, 0.74, fibres)

return timber:bake(size)
