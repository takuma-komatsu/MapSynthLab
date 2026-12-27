local cork = mapsynth.bark({
    years = 69, width = 93,
    length = 146, opening = 48,
    lean = 0.88, flakes = 7,
    shards = 5, grit = 0.41
})

local pores = mapsynth.fbm(28, 4)
cork:tint({0.68, 0.36, 0.15}, 0.68)
cork:blend_color(pores,
    {0.17, 0.07, 0.024}, 0.68)
cork:deposit(pores, -3)
cork:roughness(0.94, 0.78)
cork:relief(1.5)

return cork:bake(size)
