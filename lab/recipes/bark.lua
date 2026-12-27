-- Warm, split oak
local oak = mapsynth.bark({
    seed = seed,
    years = 44,
    knots = 6,
    moss = 0.32
})

-- Bring out the ridges
oak:tint({0.42, 0.17, 0.05}, 0.24)
oak:relief(1.35)
oak:weather(0.18)

return oak:bake(size)
