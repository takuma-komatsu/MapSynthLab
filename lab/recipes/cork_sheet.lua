-- Pack light cork granules into a darker binder and sand them flat.
local cork = mapsynth.gravel({
    seed = seed, density = 1.27, bed = 3,
    soil = {0.132, 0.051, 0.017},
    damp = {0.047, 0.017, 0.006},
    soil_roughness = 0.92, grit = 0.31
})

local flecks = mapsynth.fbm(23, 3, 20)
local gaps = mapsynth.fbm(30, 2, 32)
cork:tint({0.69, 0.34, 0.12}, 0.88)
cork:blend_color(flecks, {0.88, 0.56, 0.24}, 0.78)
cork:roughness(0.79, 0.84)
cork:relief(0.095)
cork:deposit(gaps, -0.85)
cork:blend_color(gaps, {0.17, 0.058, 0.019}, 0.72)
cork:roughness(0.97, 0.88, gaps)

return cork:bake(size)
