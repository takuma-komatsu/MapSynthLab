-- Flatten a dense tangle of fibers into a heathered violet nap.
local felt = mapsynth.grass({
    seed = seed, density = 1.18, bed = 3,
    soil = {0.08, 0.036, 0.12},
    damp = {0.036, 0.018, 0.065},
    soil_roughness = 0.97, grit = 0.22
})

local dye = mapsynth.fbm(5, 5, 8)
local nap = mapsynth.fbm(22, 3, 16)
felt:tint({0.21, 0.058, 0.34}, 1)
felt:blend_color(dye, {0.34, 0.071, 0.31}, 0.62)
felt:blend_color(nap, {0.52, 0.3, 0.74}, 0.33)
felt:relief(0.068)
felt:deposit(nap, 0.64)
felt:roughness(0.97, 0.95)

return felt:bake(size)
