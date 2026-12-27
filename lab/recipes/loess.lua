local dust = mapsynth.sand({
    density = 0.085, bed = 19,
    soil = {0.48, 0.32, 0.15},
    damp = {0.15, 0.067, 0.026},
    grit = 0.51
})

local drifts = mapsynth.fbm(11, 4, 3)
dust:blend_color(drifts,
    {0.68, 0.52, 0.32}, 0.75)
dust:deposit(drifts, 18)
dust:weather(0.31)
dust:relief(1.34)

return dust:bake(size)
