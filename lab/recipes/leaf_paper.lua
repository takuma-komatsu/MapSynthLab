-- Press leaf silhouettes into thin, pale blue pulp.
local sheet = mapsynth.leaves({
    seed = seed, density = 0.033, bed = 2,
    soil = {0.48, 0.66, 0.68},
    damp = {0.29, 0.43, 0.48},
    soil_roughness = 0.93, grit = 0.062
})

local fibres = mapsynth.fbm(6, 3, 32)
local veil = mapsynth.fbm(13, 4, 11)
sheet:relief(0.054)
sheet:blend_color(veil, {0.52, 0.58, 0.57}, 0.41)
sheet:roughness(0.86, 0.8)
sheet:deposit(fibres, 0.22)
sheet:blend_color(fibres, {0.37, 0.45, 0.47}, 0.26)

return sheet:bake(size)
