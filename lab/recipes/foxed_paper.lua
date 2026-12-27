-- Small rust-colored spots break up old water stains.
local page = mapsynth.sand({
    seed = seed, density = 0.006, bed = 4,
    soil = {0.71, 0.53, 0.3},
    damp = {0.45, 0.29, 0.13},
    soil_roughness = 0.83, grit = 0.1
})

local stain = mapsynth.fbm(4, 3)
local spots = mapsynth.fbm(31, 3, 27)
local creases = mapsynth.fbm(17, 3, 3)
page:relief(0.12)
page:blend_color(stain, {0.39, 0.21, 0.08}, 0.73)
page:blend_color(spots, {0.29, 0.091, 0.024}, 0.52)
page:roughness(0.98, 0.85, spots)
page:deposit(creases, -0.67)
page:blend_color(creases, {0.69, 0.56, 0.35}, 0.42)

return page:bake(size)
