local clay = mapsynth.mud_leaves({
    density = 0.071, bed = 32,
    soil = {0.34, 0.081, 0.023},
    damp = {0.15, 0.026, 0.01},
    grit = 0.31
})

local rust = mapsynth.fbm(5, 6)
clay:tint({0.65, 0.082, 0.015}, 0.75)
clay:blend_color(rust,
    {0.94, 0.39, 0.072}, 0.63)
clay:roughness(0.91, 0.89)
clay:relief(1.33)

return clay:bake(size)
