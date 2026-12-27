-- Late autumn
local leaves = mapsynth.leaves({
    seed = seed,
    density = 1.2
})

local maple = {0.48, 0.085, 0.022}
local patches = mapsynth.fbm(6, 3)

leaves:blend_color(patches, maple)
leaves:relief(1.22)

return leaves:bake(size)
