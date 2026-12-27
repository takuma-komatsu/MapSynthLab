-- After the rain
local mud = mapsynth.mud_leaves({
    seed = seed
})

local clay = {0.23, 0.10, 0.05}
mud:tint(clay, 0.15)
mud:roughness(0.24, 0.55)

return mud:bake(size)
