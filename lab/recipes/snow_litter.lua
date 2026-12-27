-- Flatten the wet leaves before adding the first snow.
local leaves = mapsynth.leaves({
    seed = seed, density = 0.59, bed = 16,
    soil = {0.077, 0.039, 0.02},
    damp = {0.03, 0.021, 0.018},
    soil_roughness = 0.52
})

local snow = mapsynth.fbm(3, 5)
local crumbs = mapsynth.fbm(21, 3, 17)
leaves:relief(0.58)
leaves:roughness(0.36, 0.74)
leaves:blend_color(crumbs, {0.68, 0.76, 0.86}, 0.32)
leaves:blend_color(snow, {0.86, 0.94, 1}, 0.99)
leaves:deposit(snow, 19)
leaves:roughness(0.94, 1, snow)

return leaves:bake(size)
