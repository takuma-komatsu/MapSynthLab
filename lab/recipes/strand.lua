local beach = mapsynth.sand({
    density = 0.22, bed = 8,
    soil = {0.48, 0.34, 0.19},
    damp = {0.12, 0.083, 0.046}
})

local tide = mapsynth.fbm(2, 4, 5)
beach:blend_color(tide,
    {0.145, 0.083, 0.048}, 0.82)
beach:roughness(0.12, 0.94, tide)
beach:deposit(tide, -12)
beach:relief(0.67)

return beach:bake(size)
