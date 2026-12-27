-- A thin white coat breaks away to reveal an ochre ground.
local wall = mapsynth.sand({
    seed = seed, density = 0.067, bed = 12,
    soil = {0.37, 0.15, 0.066},
    damp = {0.16, 0.07, 0.024},
    soil_roughness = 0.74, grit = 0.17
})

local lime = mapsynth.fbm(4, 5)
local powder = mapsynth.fbm(12, 4, 15)
local loss = mapsynth.fbm(26, 3)
wall:blend_color(powder, {0.84, 0.75, 0.57}, 0.63)
wall:blend_color(lime, {0.87, 0.85, 0.76}, 0.98)
wall:deposit(lime, 1.8)
wall:roughness(0.98, 1, lime)
wall:blend_color(loss, {0.51, 0.26, 0.115}, 0.45)
wall:deposit(loss, -1.2)

return wall:bake(size)
