-- Sun-bleached meadow
local grass = mapsynth.grass({
    seed = seed,
    density = 1.1
})

local dry = mapsynth.fbm(3, 3)
local straw = {0.51, 0.32, 0.08}
grass:blend_color(dry, straw, 0.62)
grass:weather(0.14)

return grass:bake(size)
