-- Distort two scales of veins under a cloudy calcite wash.
local stone = mapsynth.sand({
    seed = seed, density = 0, bed = 2,
    soil = {0.62, 0.64, 0.63},
    damp = {0.38, 0.43, 0.48},
    soil_roughness = 0.35, grit = 0.04
})

local grey = mapsynth.edges(3, 0.145, 0.66)
local calcite = mapsynth.fbm(3, 5, 6)
local threads = mapsynth.edges(5, 0.051, 0.53)
stone:blend_color(grey, {0.065, 0.081, 0.118}, 0.89)
stone:blend_color(threads, {0.19, 0.14, 0.1}, 0.69)
stone:blend_color(calcite, {0.68, 0.67, 0.66}, 0.81)
stone:relief(0.09)
stone:roughness(0.195, 0.97)
stone:roughness(0.29, 0.68, grey)

return stone:bake(size)
