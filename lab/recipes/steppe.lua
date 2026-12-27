local steppe = mapsynth.grass({
    density = 0.28, bed = 26,
    soil = {0.41, 0.21, 0.09},
    damp = {0.19, 0.08, 0.03},
    grit = 0.34
})

local straw = mapsynth.fbm(9, 3, 17)
steppe:blend_color(straw,
    {0.73, 0.51, 0.13}, 0.76)
steppe:weather(0.26)
steppe:roughness(0.95, 0.71)
steppe:relief(1.65)

return steppe:bake(size)
