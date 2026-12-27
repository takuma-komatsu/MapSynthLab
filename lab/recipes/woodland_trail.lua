-- A wide, compacted tread through darker woodland litter.
local trail = mapsynth.forest_floor({
    seed = seed, density = 0.47, bed = 26,
    soil = {0.11, 0.072, 0.032},
    damp = {0.042, 0.03, 0.017}, grit = 0.19
})

local tread = mapsynth.fbm(3, 2, 1)
local scuffs = mapsynth.fbm(17, 3, 5)
local moss = mapsynth.fbm(7, 5)
trail:relief(0.7)
trail:blend_color(moss, {0.12, 0.2, 0.043}, 0.7)
trail:deposit(moss, 6)
trail:blend_color(tread, {0.71, 0.46, 0.25}, 0.87)
trail:deposit(tread, -18)
trail:roughness(0.58, 0.9, tread)
trail:deposit(scuffs, -2.5)

return trail:bake(size)
