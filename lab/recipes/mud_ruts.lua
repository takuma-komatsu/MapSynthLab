-- Churned ridges break up the long water-filled grooves.
local mud = mapsynth.mud_leaves({
    seed = seed, density = 0.12, bed = 31,
    soil = {0.23, 0.135, 0.067},
    damp = {0.048, 0.025, 0.016}, grit = 0.15
})

local churn = mapsynth.fbm(7, 4, 1)
local ruts = mapsynth.fbm(7, 1, 1)
local clods = mapsynth.fbm(18, 3, 23)
mud:deposit(churn, 17)
mud:blend_color(churn, {0.56, 0.3, 0.13}, 0.79)
mud:deposit(clods, 6)
mud:roughness(0.49, 0.87)
mud:deposit(ruts, -30)
mud:relief(1.47)
mud:blend_color(ruts, {0.057, 0.046, 0.033}, 0.97)
mud:roughness(0.12, 1, ruts)

return mud:bake(size)
