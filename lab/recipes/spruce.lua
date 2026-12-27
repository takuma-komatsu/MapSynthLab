local spruce = mapsynth.bark({
    years = 58, moss = 0.96,
    width = 128, ridge = 3,
    knots = 4, shards = 2,
    opening = 33, length = 345
})

local cushion = mapsynth.fbm(5, 6)
local tips = mapsynth.fbm(20, 3)
spruce:blend_color(cushion,
    {0.12, 0.32, 0.025}, 0.91)
spruce:deposit(cushion, 12)
spruce:roughness(0.96, 0.95, cushion)
spruce:blend_color(tips,
    {0.32, 0.45, 0.09}, 0.37)

return spruce:bake(size)
