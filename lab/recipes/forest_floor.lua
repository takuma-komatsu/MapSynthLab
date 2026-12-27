-- Under the canopy
local earth = mapsynth.forest_floor({
    seed = seed,
    density = 0.82
})

local shade = mapsynth.fbm(4, 5)
local fern = {0.09, 0.18, 0.03}

earth:blend_color(shade, fern, 0.44)
earth:relief(1.1)

return earth:bake(size)
