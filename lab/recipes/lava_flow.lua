-- Glossy folds rise through a dull, oxidized lava crust.
local lava = mapsynth.rock({
    seed = seed, facets = 14, chips = 160,
    step = 13, joints = 22, rounding = 15,
    erosion = 29, grit = 0.21
})

local oxide = mapsynth.fbm(6, 5)
local folds = mapsynth.fbm(4, 3, 18)
local creases = mapsynth.fbm(6, 2, 31)
lava:tint({0.041, 0.035, 0.041}, 0.99)
lava:blend_color(oxide, {0.48, 0.116, 0.044}, 0.83)
lava:deposit(folds, 24)
lava:blend_color(folds, {0.113, 0.128, 0.16}, 0.82)
lava:roughness(0.35, 0.9, folds)
lava:deposit(creases, -8)
lava:roughness(0.78, 0.73, creases)

return lava:bake(size)
