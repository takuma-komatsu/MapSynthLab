-- Rain-darkened gravel
local gravel = mapsynth.gravel({
    seed = seed,
    density = 1.2
})

local slate = {0.05, 0.08, 0.13}
gravel:tint(slate, 0.46)
gravel:roughness(0.23, 0.74)

return gravel:bake(size)
