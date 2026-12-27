-- Weathered stone
local rock = mapsynth.rock({
    seed = seed,
    facets = 9,
    chips = 1800
})

-- Grow lichen in patches
local moss = mapsynth.fbm(6, 4)
local sage = {0.16, 0.24, 0.06}

rock:weather(0.35)
rock:blend_color(moss, sage, 0.68)
rock:relief(1.2)

return rock:bake(size)
