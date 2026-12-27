-- Iron-rich sand
local sand = mapsynth.sand({
    seed = seed,
    density = 0.45,
    grit = 0.28
})

local rust = mapsynth.fbm(3, 5)
local ochre = {0.62, 0.21, 0.07}
sand:blend_color(rust, ochre, 0.55)
sand:relief(1.5)

return sand:bake(size)
