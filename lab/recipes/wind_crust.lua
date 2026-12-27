-- Long compacted ribs with smaller cuts across their flanks.
local crust = mapsynth.sand({
    seed = seed, density = 0, bed = 11,
    soil = {0.49, 0.63, 0.72},
    damp = {0.3, 0.42, 0.59},
    soil_roughness = 0.57, grit = 0.07
})

local ribs = mapsynth.fbm(3, 3, 11)
local scour = mapsynth.fbm(7, 2, 32)
local glaze = mapsynth.fbm(2, 3, 5)
crust:deposit(ribs, 28)
crust:blend_color(ribs, {0.59, 0.62, 0.65}, 0.93)
crust:roughness(0.84, 0.88, ribs)
crust:deposit(scour, -8)
crust:blend_color(scour, {0.23, 0.32, 0.41}, 0.52)
crust:relief(1.42)
crust:roughness(0.29, 0.72, glaze)

return crust:bake(size)
