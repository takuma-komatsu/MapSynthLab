-- The broken salt crust stands above pockets of shallow brine.
local salt = mapsynth.sand({
    seed = seed, density = 0.027, bed = 8,
    soil = {0.63, 0.6, 0.51},
    damp = {0.24, 0.23, 0.19},
    soil_roughness = 0.79, grit = 0.18
})

local crust = mapsynth.fbm(7, 5)
local brine = mapsynth.fbm(3, 3, 4)
local grit = mapsynth.fbm(32, 2)
salt:blend_color(crust, {0.64, 0.64, 0.6}, 0.94)
salt:deposit(crust, 12)
salt:roughness(0.98, 0.9, crust)
salt:deposit(grit, 2.4)
salt:blend_color(brine, {0.23, 0.3, 0.31}, 0.86)
salt:roughness(0.17, 0.95, brine)
salt:deposit(brine, -7)

return salt:bake(size)
