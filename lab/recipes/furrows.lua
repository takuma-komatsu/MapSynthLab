local field = mapsynth.forest_floor({
    density = 0.13, bed = 9,
    grit = 0.56, soil_roughness = 0.74
})

local rows = mapsynth.fbm(19, 2, 1)
field:tint({0.32, 0.126, 0.047}, 0.67)
field:blend_color(rows,
    {0.066, 0.024, 0.01}, 0.81)
field:deposit(rows, -29)
field:roughness(0.4, 0.68, rows)
field:relief(1.65)

return field:bake(size)
