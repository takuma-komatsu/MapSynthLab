local ash = mapsynth.sand({
    density = 0.32, bed = 18,
    soil = {0.021, 0.02, 0.024},
    damp = {0.006, 0.007, 0.009},
    grit = 0.79, soil_roughness = 0.49
})

local flecks = mapsynth.fbm(30, 3)
ash:tint({0.023, 0.023, 0.032}, 0.79)
ash:blend_color(flecks,
    {0.14, 0.15, 0.18}, 0.39)
ash:roughness(0.31, 0.77)
ash:relief(1.7)

return ash:bake(size)
