local ore = mapsynth.rock({
    facets = 12, chips = 1330,
    erosion = 39, step = 51,
    joints = 9, grit = 0.43
})

local oxide = mapsynth.fbm(7, 6)
local salts = mapsynth.fbm(17, 3)
ore:tint({0.49, 0.13, 0.039}, 0.84)
ore:roughness(0.33, 0.78)
ore:blend_color(oxide,
    {0.016, 0.42, 0.32}, 0.97)
ore:deposit(oxide, 7)
ore:roughness(0.93, 1, oxide)
ore:blend_color(salts,
    {0.16, 0.53, 0.54}, 0.45)

return ore:bake(size)
