-- Compress the blades into the clay before adding trowel marks.
local wall = mapsynth.grass({
    seed = seed, density = 0.051, bed = 13,
    soil = {0.22, 0.128, 0.047},
    damp = {0.11, 0.078, 0.031},
    soil_roughness = 0.91, grit = 0.24
})

local trowel = mapsynth.fbm(8, 3, 5)
local sand = mapsynth.fbm(27, 3, 19)
wall:weather(0.52)
wall:tint({0.72, 0.44, 0.15}, 0.88)
wall:relief(0.31)
wall:deposit(trowel, -3)
wall:roughness(0.64, 0.76, trowel)
wall:blend_color(sand, {0.62, 0.49, 0.27}, 0.36)
wall:deposit(sand, 1.3)

return wall:bake(size)
