-- Orange precipitate collects between streaks of wet gravel.
local stream = mapsynth.gravel({
    seed = seed, density = 0.79, bed = 22,
    soil = {0.24, 0.049, 0.014},
    damp = {0.071, 0.019, 0.009},
    soil_roughness = 0.53
})

local rust = mapsynth.fbm(9, 4, 4)
local ochre = mapsynth.fbm(22, 3, 7)
local water = mapsynth.fbm(11, 4, 3)
stream:blend_color(rust, {0.83, 0.14, 0.022}, 0.97)
stream:deposit(rust, 9)
stream:roughness(0.84, 0.92, rust)
stream:blend_color(ochre, {0.98, 0.47, 0.081}, 0.66)
stream:blend_color(water, {0.115, 0.071, 0.052}, 0.87)
stream:deposit(water, -13)
stream:roughness(0.11, 0.99, water)

return stream:bake(size)
