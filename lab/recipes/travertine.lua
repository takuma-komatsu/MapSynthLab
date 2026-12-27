local tile = mapsynth.rock({
    facets = 2, chips = 2700,
    step = 1, joints = 0,
    erosion = 2, grit = 0.19
})

local bands = mapsynth.fbm(3, 5, 14)
local pits = mapsynth.fbm(31, 3)
tile:tint({0.92, 0.70, 0.42}, 0.96)
tile:blend_color(bands,
    {0.94, 0.89, 0.74}, 0.8)
tile:blend_color(pits,
    {0.30, 0.19, 0.10}, 0.68)
tile:deposit(pits, -4)
tile:roughness(0.28, 0.89)
tile:roughness(0.9, 0.9, pits)
tile:relief(0.62)

return tile:bake(size)
