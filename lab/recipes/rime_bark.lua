-- Two coats build opaque rime over the darker furrows.
local trunk = mapsynth.bark({
    seed = seed, years = 47, width = 138,
    length = 580, opening = 34, lean = 0.34,
    flakes = 2.5, shards = 3, ridge = 4, knots = 3
})

local rime = mapsynth.fbm(10, 4, 3)
local tips = mapsynth.fbm(28, 3, 13)
trunk:weather(0.65)
trunk:roughness(0.47, 0.74)
trunk:blend_color(rime, {0.55, 0.73, 0.86}, 0.92)
trunk:blend_color(rime, {0.76, 0.86, 0.93}, 0.96)
trunk:deposit(rime, 7)
trunk:roughness(0.91, 1, rime)
trunk:blend_color(tips, {0.66, 0.73, 0.76}, 0.45)
trunk:deposit(tips, 1.6)

return trunk:bake(size)
