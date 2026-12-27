-- Dark, glossy runs thicken over a honey-colored ground.
local pot = mapsynth.sand({
    seed = seed, density = 0, bed = 5,
    soil = {0.51, 0.212, 0.032},
    damp = {0.28, 0.08, 0.013},
    soil_roughness = 0.47, grit = 0.053
})

local amber = mapsynth.fbm(10, 3, 2)
local runs = mapsynth.fbm(24, 2, 3)
local cloud = mapsynth.fbm(7, 4)
pot:relief(0.26)
pot:blend_color(cloud, {0.89, 0.44, 0.079}, 0.63)
pot:blend_color(amber, {0.29, 0.056, 0.008}, 0.92)
pot:deposit(amber, 2.3)
pot:blend_color(runs, {0.16, 0.033, 0.011}, 0.74)
pot:deposit(runs, 1.5)
pot:roughness(0.22, 0.95)
pot:roughness(0.093, 0.98, runs)

return pot:bake(size)
