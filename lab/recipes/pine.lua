local pine = mapsynth.bark({
    years = 53, width = 146,
    knots = 5, length = 275,
    flakes = 6, shards = 6.5,
    opening = 41, lean = 0.65
})

local plates = mapsynth.fbm(10, 3, 7)
pine:weather(0.28)
pine:blend_color(plates,
    {0.59, 0.222, 0.068}, 0.82)
pine:deposit(plates, 4)
pine:relief(1.65)

return pine:bake(size)
