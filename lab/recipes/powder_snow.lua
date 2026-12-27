-- Soft banks carry a finer, drier dusting of snow.
local powder = mapsynth.sand({
    seed = seed, density = 0, bed = 27,
    soil = {0.58, 0.69, 0.79},
    damp = {0.25, 0.36, 0.52},
    soil_roughness = 0.89, grit = 0.045
})

local banks = mapsynth.fbm(3, 3, 4)
local dust = mapsynth.fbm(25, 3)
powder:deposit(banks, 26)
powder:blend_color(banks, {0.55, 0.57, 0.61}, 0.88)
powder:deposit(dust, 1.8)
powder:roughness(0.99, 0.82, dust)

return powder:bake(size)
