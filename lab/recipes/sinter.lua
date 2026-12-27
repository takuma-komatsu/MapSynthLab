-- Lift broad shelves, then cut back a more ragged version.
local spring = mapsynth.sand({
    seed = seed, density = 0, bed = 15,
    soil = {0.52, 0.37, 0.21},
    damp = {0.17, 0.18, 0.14},
    soil_roughness = 0.71, grit = 0.09
})

local shelves = mapsynth.fbm(4, 1, 12)
local pools = mapsynth.fbm(4, 4, 12)
local chalk = mapsynth.fbm(19, 3, 24)
spring:deposit(shelves, 28)
spring:blend_color(shelves, {0.86, 0.81, 0.64}, 0.95)
spring:deposit(chalk, 2.5)
spring:roughness(0.94, 0.86, chalk)
spring:deposit(pools, -23)
spring:blend_color(pools, {0.075, 0.3, 0.29}, 0.92)
spring:roughness(0.18, 0.96, pools)

return spring:bake(size)
