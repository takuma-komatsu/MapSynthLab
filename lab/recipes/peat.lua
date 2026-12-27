local peat = mapsynth.mud_leaves({
    density = 0.52, bed = 47,
    soil = {0.064, 0.062, 0.013},
    damp = {0.018, 0.025, 0.011},
    soil_roughness = 0.56
})

local reeds = mapsynth.fbm(6, 5)
peat:tint({0.032, 0.045, 0.019}, 0.72)
peat:blend_color(reeds,
    {0.29, 0.33, 0.052}, 0.69)
peat:deposit(reeds, 21)
peat:roughness(0.97, 0.89, reeds)

return peat:bake(size)
