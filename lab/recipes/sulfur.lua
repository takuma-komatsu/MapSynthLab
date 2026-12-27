-- A chalky halo and friable yellow deposits on broken rock.
local vent = mapsynth.rock({
    seed = seed, facets = 11, chips = 1410,
    step = 31, joints = 13, rounding = 17,
    erosion = 54, grit = 0.32
})

local bleached = mapsynth.fbm(4, 3)
local yellow = mapsynth.fbm(4, 6)
local bloom = mapsynth.fbm(16, 4, 15)
vent:tint({0.19, 0.19, 0.16}, 0.9)
vent:blend_color(bleached, {0.82, 0.83, 0.68}, 0.93)
vent:blend_color(yellow, {0.88, 0.65, 0.018}, 0.98)
vent:deposit(yellow, 15)
vent:roughness(0.59, 0.83, yellow)
vent:blend_color(bloom, {0.59, 0.54, 0.09}, 0.6)
vent:deposit(bloom, 4)
vent:roughness(0.98, 0.96, bloom)

return vent:bake(size)
