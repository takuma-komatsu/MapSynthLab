local scree = mapsynth.gravel({
    density = 1.5, bed = 37,
    grit = 0.43, soil_roughness = 0.98
})

local shale = mapsynth.fbm(11, 6)
scree:weather(0.89)
scree:blend_color(shale,
    {0.1, 0.12, 0.14}, 0.81)
scree:deposit(shale, 15)
scree:relief(2.17)

return scree:bake(size)
