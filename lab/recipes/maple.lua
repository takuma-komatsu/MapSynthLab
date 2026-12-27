local maple = mapsynth.leaves({
    density = 1.48, bed = 7,
    grit = 0.18
})

local flame = mapsynth.fbm(5, 4)
local gold = mapsynth.fbm(15, 3)
maple:tint({0.43, 0.012, 0.017}, 0.94)
maple:blend_color(flame,
    {0.92, 0.047, 0.01}, 0.84)
maple:blend_color(gold,
    {0.95, 0.45, 0.07}, 0.52)
maple:roughness(0.49, 0.72)
maple:relief(1.68)

return maple:bake(size)
