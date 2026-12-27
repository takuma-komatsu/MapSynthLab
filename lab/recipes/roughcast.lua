-- Project a coarse coat of mortar over a lumpy aggregate bed.
local render = mapsynth.gravel({
    seed = seed, density = 1.16, bed = 19,
    soil = {0.38, 0.35, 0.32},
    damp = {0.19, 0.181, 0.175},
    soil_roughness = 0.94, grit = 0.26
})

local spray = mapsynth.fbm(31, 3, 28)
local clumps = mapsynth.fbm(14, 3, 16)
render:tint({0.76, 0.7, 0.58}, 0.99)
render:deposit(spray, 4.7)
render:deposit(clumps, 5.6)
render:relief(1.18)
render:blend_color(clumps, {0.54, 0.49, 0.42}, 0.49)
render:roughness(0.96, 0.91)

return render:bake(size)
