-- Low, worn slabs with rounded edges and recessed joints.
local paving = mapsynth.gravel({
    seed = seed, density = 0.023, bed = 7,
    soil = {0.29, 0.34, 0.36},
    damp = {0.11, 0.14, 0.18}, grit = 0.18
})

local buff = mapsynth.fbm(4, 3, 5)
local wear = mapsynth.fbm(3, 3, 2)
local grout = mapsynth.edges(4, 0.094, 0.056)
paving:blend_color(buff, {0.63, 0.46, 0.27}, 0.78)
paving:roughness(0.66, 0.74)
paving:roughness(0.32, 0.8, wear)
paving:deposit(wear, -2)
paving:blend_color(grout, {0.048, 0.046, 0.04}, 1)
paving:deposit(grout, -21)
paving:roughness(0.91, 1, grout)

return paving:bake(size)
