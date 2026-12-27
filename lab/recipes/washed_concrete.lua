-- Leave pebble tops proud of the pale cement paste.
local slab = mapsynth.gravel({
    seed = seed, density = 0.73, bed = 2,
    soil = {0.54, 0.51, 0.44},
    damp = {0.33, 0.31, 0.28},
    soil_roughness = 0.96, grit = 0.12
})

local wash = mapsynth.fbm(11, 4)
local sand = mapsynth.fbm(26, 2, 31)
slab:relief(0.68)
slab:weather(0.26)
slab:deposit(wash, -2.3)
slab:blend_color(wash, {0.26, 0.25, 0.24}, 0.39)
slab:roughness(0.43, 0.44, wash)
slab:deposit(sand, 0.65)

return slab:bake(size)
