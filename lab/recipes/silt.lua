local silt = mapsynth.mud_leaves({
    density = 0.024, bed = 5,
    soil = {0.14, 0.13, 0.12},
    damp = {0.07, 0.062, 0.051},
    soil_roughness = 0.39
})

local water = mapsynth.fbm(3, 4, 11)
silt:weather(0.67)
silt:blend_color(water,
    {0.07, 0.094, 0.104}, 0.86)
silt:roughness(0.095, 0.96, water)
silt:deposit(water, -6)
silt:relief(0.7)

return silt:bake(size)
