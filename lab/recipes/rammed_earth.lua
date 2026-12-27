-- Wide lifts of compacted earth with thinner iron-rich seams.
local wall = mapsynth.gravel({
    seed = seed, density = 0.093, bed = 7,
    soil = {0.44, 0.25, 0.12},
    damp = {0.21, 0.099, 0.046},
    soil_roughness = 0.88, grit = 0.21
})

local lifts = mapsynth.fbm(1, 2, 7)
local seams = mapsynth.fbm(2, 2, 23)
local lime = mapsynth.fbm(4, 3, 12)
wall:relief(0.56)
wall:blend_color(lifts, {0.32, 0.104, 0.043}, 0.84)
wall:deposit(lifts, 3.4)
wall:blend_color(lime, {0.8, 0.63, 0.39}, 0.68)
wall:blend_color(seams, {0.48, 0.19, 0.086}, 0.71)
wall:deposit(seams, -1.9)
wall:roughness(0.95, 0.7, seams)

return wall:bake(size)
