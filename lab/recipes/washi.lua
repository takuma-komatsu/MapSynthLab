-- Cross two faint fiber directions over clouds of ivory pulp.
local paper = mapsynth.sand({
    seed = seed, density = 0, bed = 2,
    soil = {0.67, 0.61, 0.49},
    damp = {0.42, 0.38, 0.28},
    soil_roughness = 0.91, grit = 0.068
})

local pulp = mapsynth.fbm(6, 4)
local long = mapsynth.fbm(32, 3, 4)
local cross = mapsynth.fbm(7, 3, 29)
paper:relief(0.17)
paper:blend_color(pulp, {0.52, 0.5, 0.44}, 0.68)
paper:deposit(long, 0.37)
paper:blend_color(long, {0.31, 0.27, 0.18}, 0.56)
paper:deposit(cross, 0.24)
paper:blend_color(cross, {0.54, 0.53, 0.46}, 0.62)
paper:roughness(0.99, 0.82, cross)

return paper:bake(size)
