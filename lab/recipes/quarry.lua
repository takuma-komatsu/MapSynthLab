local dust = mapsynth.gravel({
    density = 0.24, bed = 7,
    soil = {0.49, 0.465, 0.39},
    damp = {0.17, 0.156, 0.117},
    grit = 0.68
})

local powder = mapsynth.fbm(6, 5)
dust:weather(0.63)
dust:blend_color(powder,
    {0.84, 0.78, 0.64}, 0.66)
dust:deposit(powder, 6)
dust:relief(0.84)

return dust:bake(size)
