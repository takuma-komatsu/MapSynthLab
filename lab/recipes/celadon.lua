-- Retain fine crazing in the color under a smooth jade glaze.
local glaze = mapsynth.sand({
    seed = seed, density = 0, bed = 4,
    soil = {0.28, 0.56, 0.42},
    damp = {0.12, 0.37, 0.31}, grit = 0.017
})

local jade = mapsynth.fbm(5, 3, 4)
local cloud = mapsynth.fbm(9, 4)
local craze = mapsynth.edges(15, 0.079, 0.073)
glaze:relief(0.17)
glaze:blend_color(cloud, {0.45, 0.55, 0.41}, 0.33)
glaze:blend_color(jade, {0.21, 0.47, 0.32}, 0.38)
glaze:roughness(0.135, 0.99)
glaze:roughness(0.24, 0.67, cloud)
glaze:blend_color(craze, {0.065, 0.17, 0.12}, 0.84)
glaze:deposit(craze, -0.36)
glaze:roughness(0.34, 0.65, craze)

return glaze:bake(size)
