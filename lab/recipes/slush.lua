-- Dark meltwater cuts through granular piles along the road.
local slush = mapsynth.gravel({
    seed = seed, density = 0.36, bed = 17,
    soil = {0.15, 0.16, 0.17},
    damp = {0.035, 0.041, 0.049},
    soil_roughness = 0.43, grit = 0.24
})

local lumps = mapsynth.fbm(13, 4, 9)
local melt = mapsynth.fbm(5, 4, 2)
slush:blend_color(lumps, {0.92, 0.95, 0.98}, 0.96)
slush:deposit(lumps, 14)
slush:roughness(0.63, 0.84, lumps)
slush:blend_color(melt, {0.066, 0.072, 0.083}, 0.93)
slush:deposit(melt, -11)
slush:roughness(0.13, 0.97, melt)

return slush:bake(size)
