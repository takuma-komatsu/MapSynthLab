local lawn = mapsynth.grass({
    density = 1.49, bed = 3,
    soil = {0.05, 0.12, 0.019},
    damp = {0.023, 0.048, 0.012}
})

local sun = mapsynth.fbm(4, 5)
lawn:tint({0.071, 0.32, 0.027}, 0.77)
lawn:blend_color(sun,
    {0.28, 0.6, 0.061}, 0.61)
lawn:roughness(0.56, 0.73)
lawn:relief(1.35)

return lawn:bake(size)
