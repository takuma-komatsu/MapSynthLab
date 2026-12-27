local litter = mapsynth.leaves({
    density = 0.26, bed = 29,
    soil = {0.041, 0.026, 0.022},
    damp = {0.017, 0.009, 0.007},
    soil_roughness = 0.51
})

local mould = mapsynth.fbm(7, 6)
litter:weather(0.38)
litter:blend_color(mould,
    {0.046, 0.116, 0.033}, 0.79)
litter:roughness(0.26, 0.63)
litter:deposit(mould, 6)

return litter:bake(size)
