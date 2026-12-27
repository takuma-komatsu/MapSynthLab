-- Elongated ink streaks and broken cream flecks in a teal sheet.
local lino = mapsynth.sand({
    seed = seed, density = 0, bed = 3,
    soil = {0.038, 0.23, 0.235},
    damp = {0.012, 0.093, 0.15},
    soil_roughness = 0.49, grit = 0.12
})

local ink = mapsynth.fbm(16, 4, 5)
local jade = mapsynth.fbm(8, 4, 9)
local flecks = mapsynth.fbm(31, 3, 13)
lino:blend_color(ink, {0.024, 0.076, 0.13}, 0.94)
lino:blend_color(jade, {0.14, 0.61, 0.43}, 0.82)
lino:blend_color(flecks, {0.86, 0.79, 0.52}, 0.65)
lino:relief(0.16)
lino:deposit(flecks, 0.19)
lino:roughness(0.34, 0.89)
lino:roughness(0.54, 0.67, ink)

return lino:bake(size)
