-- Deep, narrow splits separate nearly level plates of dried mud.
local clay = mapsynth.sand({
    seed = seed, density = 0.012, bed = 9,
    soil = {0.49, 0.224, 0.081},
    damp = {0.225, 0.079, 0.032}, grit = 0.19
})

local silt = mapsynth.fbm(6, 4, 8)
local fines = mapsynth.fbm(24, 3)
local cracks = mapsynth.edges(8, 0.13, 0.19)
clay:blend_color(silt, {0.69, 0.49, 0.29}, 0.73)
clay:deposit(fines, -1.2)
clay:roughness(0.77, 0.75, fines)
clay:blend_color(cracks, {0.042, 0.014, 0.005}, 1)
clay:deposit(cracks, -17)
clay:roughness(0.96, 1, cracks)

return clay:bake(size)
