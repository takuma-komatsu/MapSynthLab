local coal = mapsynth.bark({
    years = 74, width = 72,
    length = 185, flakes = 4,
    shards = 7, opening = 44,
    ridge = 4, grit = 0.6
})

local ash = mapsynth.fbm(13, 6)
coal:tint({0.013, 0.011, 0.015}, 0.92)
coal:roughness(0.38, 0.9)
coal:blend_color(ash,
    {0.23, 0.24, 0.27}, 0.48)
coal:roughness(0.95, 0.97, ash)
coal:relief(1.86)

return coal:bake(size)
