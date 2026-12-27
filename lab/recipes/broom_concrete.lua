-- Two widths of brush drag across a fine cement skin.
local cement = mapsynth.sand({
    seed = seed, density = 0.012, bed = 4,
    soil = {0.36, 0.37, 0.36},
    damp = {0.2, 0.21, 0.22},
    soil_roughness = 0.76, grit = 0.13
})

local brush = mapsynth.fbm(1, 3, 31)
local drag = mapsynth.fbm(3, 2, 16)
local cure = mapsynth.fbm(5, 4)
cement:blend_color(cure, {0.48, 0.45, 0.39}, 0.43)
cement:deposit(drag, 1.4)
cement:deposit(brush, -2.8)
cement:blend_color(brush, {0.25, 0.26, 0.26}, 0.61)
cement:roughness(0.95, 0.84, brush)
cement:roughness(0.61, 0.47, drag)

return cement:bake(size)
