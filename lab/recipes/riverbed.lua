local river = mapsynth.gravel({
    density = 0.71, bed = 11,
    soil = {0.09, 0.12, 0.082},
    damp = {0.036, 0.058, 0.045},
    soil_roughness = 0.43
})

local algae = mapsynth.fbm(4, 4)
river:blend_color(algae,
    {0.06, 0.24, 0.17}, 0.79)
river:roughness(0.13, 0.9)
river:roughness(0.61, 0.74, algae)
river:relief(1.46)

return river:bake(size)
