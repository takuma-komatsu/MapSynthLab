-- Wide damp stains behind narrower trails of runoff.
local stucco = mapsynth.sand({
    seed = seed, density = 0.035, bed = 10,
    soil = {0.53, 0.55, 0.51},
    damp = {0.21, 0.27, 0.25},
    soil_roughness = 0.85, grit = 0.14
})

local damp = mapsynth.fbm(5, 4, 2)
local drips = mapsynth.fbm(25, 4, 4)
local dust = mapsynth.fbm(8, 5)
stucco:blend_color(damp, {0.17, 0.19, 0.15}, 0.71)
stucco:roughness(0.51, 0.82, damp)
stucco:deposit(dust, 1.2)
stucco:blend_color(drips, {0.08, 0.095, 0.094}, 0.72)
stucco:blend_color(dust, {0.51, 0.55, 0.54}, 0.85)
stucco:deposit(drips, -2.1)
stucco:roughness(0.39, 0.75, drips)

return stucco:bake(size)
