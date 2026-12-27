-- Alternate broad blue ice lenses with thin milky bands.
local glacier = mapsynth.sand({
    seed = seed, density = 0, bed = 9,
    soil = {0.34, 0.66, 0.74},
    damp = {0.15, 0.41, 0.55},
    soil_roughness = 0.41, grit = 0.03
})

local blue = mapsynth.fbm(2, 2, 7)
local milk = mapsynth.fbm(3, 3, 26)
local crust = mapsynth.fbm(12, 4)
glacier:blend_color(blue, {0.021, 0.2, 0.34}, 0.98)
glacier:roughness(0.16, 0.87, blue)
glacier:deposit(blue, -9)
glacier:blend_color(milk, {0.57, 0.64, 0.67}, 0.86)
glacier:deposit(milk, 3.5)
glacier:roughness(0.7, 0.91, milk)
glacier:deposit(crust, 1.3)

return glacier:bake(size)
