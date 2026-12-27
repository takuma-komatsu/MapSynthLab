local gypsum = mapsynth.sand({
    density = 0.045, bed = 51,
    soil = {0.79, 0.81, 0.82},
    damp = {0.45, 0.51, 0.55},
    grit = 0.18
})

local dust = mapsynth.fbm(6, 3, 2)
gypsum:blend_color(dust,
    {0.83, 0.74, 0.64}, 0.47)
gypsum:deposit(dust, 18)
gypsum:roughness(0.73, 0.55)
gypsum:relief(1.1)

return gypsum:bake(size)
