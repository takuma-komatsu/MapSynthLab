-- Overlap broad skim coats with smoother, darker trowel passes.
local plaster = mapsynth.sand({
    seed = seed, density = 0, bed = 4,
    soil = {0.55, 0.33, 0.24},
    damp = {0.31, 0.18, 0.13},
    soil_roughness = 0.53, grit = 0.036
})

local skim = mapsynth.fbm(5, 2, 9)
local polish = mapsynth.fbm(11, 2, 4)
local haze = mapsynth.fbm(3, 5, 4)
plaster:relief(0.23)
plaster:blend_color(haze, {0.68, 0.5, 0.37}, 0.53)
plaster:blend_color(skim, {0.64, 0.47, 0.36}, 0.83)
plaster:deposit(skim, 0.8)
plaster:blend_color(polish, {0.39, 0.21, 0.16}, 0.65)
plaster:roughness(0.19, 0.94, polish)
plaster:deposit(polish, -0.36)

return plaster:bake(size)
