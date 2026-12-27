-- Dark varnished stones sit close to a bed of dusty ochre.
local desert = mapsynth.gravel({
    seed = seed, density = 1.35, bed = 5,
    soil = {0.65, 0.39, 0.16},
    damp = {0.36, 0.21, 0.09},
    soil_roughness = 0.99, grit = 0.17
})

local varnish = mapsynth.fbm(16, 3, 21)
local sand = mapsynth.fbm(3, 4, 7)
desert:relief(0.85)
desert:blend_color(varnish, {0.085, 0.046, 0.041}, 0.94)
desert:roughness(0.32, 0.77, varnish)
desert:blend_color(sand, {0.77, 0.44, 0.16}, 0.64)
desert:deposit(sand, 5)
desert:roughness(0.95, 0.86, sand)

return desert:bake(size)
