local mulch = mapsynth.forest_floor({
    density = 1.46, bed = 4,
    soil_roughness = 0.99, grit = 0.17
})

local straw = mapsynth.fbm(14, 4, 5)
mulch:weather(0.52)
mulch:tint({0.59, 0.32, 0.12}, 0.47)
mulch:blend_color(straw,
    {0.81, 0.61, 0.23}, 0.52)
mulch:relief(1.83)

return mulch:bake(size)
