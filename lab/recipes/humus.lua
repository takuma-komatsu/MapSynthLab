local humus = mapsynth.forest_floor({
    density = 0.31, bed = 23,
    soil = {0.07, 0.04, 0.029},
    damp = {0.018, 0.013, 0.01},
    grit = 0.4
})

local pools = mapsynth.fbm(6, 4)
humus:tint({0.052, 0.028, 0.016}, 0.58)
humus:roughness(0.25, 0.87, pools)
humus:deposit(pools, -9)
humus:relief(1.3)

return humus:bake(size)
