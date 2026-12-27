local vein = mapsynth.rock({
    facets = 18, chips = 490,
    erosion = 6, step = 22,
    joints = 4, rounding = 12
})

local seam = mapsynth.fbm(24, 5, 4)
vein:tint({0.06, 0.047, 0.055}, 0.94)
vein:blend_color(seam,
    {0.98, 0.95, 0.91}, 1)
vein:deposit(seam, 6)
vein:roughness(0.18, 0.95, seam)
vein:relief(0.72)

return vein:bake(size)
