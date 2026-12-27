local rush = mapsynth.grass({
    density = 0.41, bed = 34,
    soil = {0.092, 0.117, 0.045},
    damp = {0.014, 0.05, 0.059},
    soil_roughness = 0.54
})

local creek = mapsynth.fbm(2, 4, 9)
rush:blend_color(creek,
    {0.03, 0.15, 0.18}, 0.88)
rush:roughness(0.14, 0.92, creek)
rush:deposit(creek, -17)
rush:relief(1.08)

return rush:bake(size)
