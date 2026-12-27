local crag = mapsynth.rock({
    facets = 7, chips = 2400,
    erosion = 46, step = 43,
    joints = 13, rounding = 19
})

local moss = mapsynth.fbm(4, 5)
local bloom = mapsynth.fbm(16, 5)
crag:weather(0.8)
crag:blend_color(moss,
    {0.09, 0.21, 0.038}, 0.93)
crag:deposit(moss, 13)
crag:blend_color(bloom,
    {0.79, 0.54, 0.06}, 0.83)
crag:deposit(bloom, 4)
crag:roughness(0.99, 0.95, moss)

return crag:bake(size)
