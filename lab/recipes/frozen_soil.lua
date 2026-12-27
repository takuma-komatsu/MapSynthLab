-- Lift uneven clods above a glossy film of frozen mud.
local earth = mapsynth.mud_leaves({
    seed = seed, density = 0.17, bed = 48,
    soil = {0.25, 0.18, 0.11},
    damp = {0.06, 0.053, 0.048}, grit = 0.37
})

local heave = mapsynth.fbm(9, 3, 11)
local crystals = mapsynth.fbm(29, 3)
earth:roughness(0.23, 0.91)
earth:deposit(heave, 25)
earth:relief(1.55)
earth:blend_color(heave, {0.56, 0.46, 0.36}, 0.79)
earth:roughness(0.89, 1, heave)
earth:blend_color(crystals, {0.73, 0.85, 0.99}, 0.69)
earth:deposit(crystals, 3)
earth:roughness(0.54, 0.69, crystals)

return earth:bake(size)
