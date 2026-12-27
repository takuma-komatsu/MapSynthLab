-- Cut two sizes of pore into the same pale, gritty matrix.
local foam = mapsynth.sand({
    seed = seed, density = 0, bed = 22,
    soil = {0.56, 0.51, 0.45},
    damp = {0.28, 0.25, 0.2},
    soil_roughness = 0.96, grit = 0.28
})

local pits = mapsynth.fbm(17, 3, 14)
local pores = mapsynth.fbm(31, 3, 29)
foam:blend_color(pits, {0.11, 0.098, 0.086}, 0.82)
foam:deposit(pits, -12)
foam:blend_color(pores, {0.17, 0.16, 0.15}, 0.74)
foam:deposit(pores, -5)
foam:roughness(0.98, 0.85, pores)

return foam:bake(size)
