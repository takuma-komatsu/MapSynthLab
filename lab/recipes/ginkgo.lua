local gold = mapsynth.leaves({
    density = 0.72, bed = 12,
    soil = {0.14, 0.14, 0.03},
    damp = {0.042, 0.021, 0.014}
})

local yellow = mapsynth.fbm(9, 3)
gold:tint({0.9, 0.57, 0.025}, 0.76)
gold:blend_color(yellow,
    {1, 0.87, 0.08}, 0.72)
gold:weather(0.09)
gold:relief(1.18)

return gold:bake(size)
