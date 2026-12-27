-- A windblown ash blanket presses down the remaining blades.
local grass = mapsynth.grass({
    seed = seed, density = 0.23, bed = 14,
    soil = {0.091, 0.082, 0.079},
    damp = {0.033, 0.029, 0.027}, grit = 0.35
})

local ash = mapsynth.fbm(7, 4, 3)
local cinders = mapsynth.fbm(26, 3)
grass:relief(0.42)
grass:weather(0.61)
grass:blend_color(ash, {0.56, 0.54, 0.55}, 0.94)
grass:deposit(ash, 12)
grass:blend_color(cinders, {0.063, 0.052, 0.059}, 0.71)
grass:deposit(cinders, 2)
grass:roughness(0.97, 0.73)

return grass:bake(size)
