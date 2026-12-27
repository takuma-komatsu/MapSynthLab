local granite = mapsynth.rock({
    facets = 27, chips = 2990,
    erosion = 9, step = 9,
    joints = 2, grit = 0.78
})

local feldspar = mapsynth.fbm(24, 5)
local mica = mapsynth.fbm(32, 2)
granite:tint({0.65, 0.37, 0.30}, 0.93)
granite:blend_color(feldspar,
    {0.88, 0.76, 0.69}, 0.84)
granite:blend_color(mica,
    {0.05, 0.035, 0.04}, 0.94)
granite:roughness(0.28, 0.83)
granite:relief(0.55)

return granite:bake(size)
