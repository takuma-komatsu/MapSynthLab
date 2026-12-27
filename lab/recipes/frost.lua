local meadow = mapsynth.grass({
    density = 0.93, bed = 18,
    grit = 0.22, soil_roughness = 0.57
})

local frost = mapsynth.fbm(5, 6)
meadow:weather(0.64)
meadow:tint({0.11, 0.21, 0.2}, 0.53)
meadow:blend_color(frost,
    {0.8, 0.91, 0.98}, 0.97)
meadow:deposit(frost, 8)
meadow:roughness(0.38, 0.7, frost)

return meadow:bake(size)
