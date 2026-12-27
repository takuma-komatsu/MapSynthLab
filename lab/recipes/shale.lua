local shale = mapsynth.rock({
    facets = 21, chips = 2240,
    step = 11, rounding = 1,
    joints = 11, erosion = 5
})

local layers = mapsynth.fbm(2, 2, 32)
shale:weather(0.92)
shale:tint({0.17, 0.20, 0.22}, 0.72)
shale:blend_color(layers,
    {0.04, 0.042, 0.07}, 0.82)
shale:deposit(layers, -18)
shale:relief(1.4)

return shale:bake(size)
