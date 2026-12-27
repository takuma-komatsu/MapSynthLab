local dune = mapsynth.sand({
    density = 0.14, bed = 6,
    soil = {0.59, 0.37, 0.15},
    damp = {0.44, 0.22, 0.074},
    grit = 0.16
})

local ripple = mapsynth.fbm(2, 2, 22)
dune:deposit(ripple, 22)
dune:blend_color(ripple,
    {0.89, 0.66, 0.31}, 0.63)
dune:relief(1.2)
dune:roughness(0.96, 0.85)

return dune:bake(size)
