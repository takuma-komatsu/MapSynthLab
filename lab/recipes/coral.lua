local shell = mapsynth.sand({
    density = 1.24, bed = 15,
    soil = {0.79, 0.49, 0.41},
    damp = {0.36, 0.14, 0.082},
    grit = 0.48
})

local coral = mapsynth.fbm(17, 4)
shell:tint({0.97, 0.74, 0.57}, 0.64)
shell:blend_color(coral,
    {0.85, 0.32, 0.24}, 0.62)
shell:deposit(coral, 4)
shell:relief(1.82)

return shell:bake(size)
