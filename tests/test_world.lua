local rng = require("sim.rng")

local function draws(seed)
    local generator, values = rng.new(seed), {}
    for i = 1, 5 do values[i] = rng.float(generator) end
    return values
end

return {
    ["generator repeats by seed and stays in [0, 1)"] = function()
        local first, second, other = draws(1), draws(1), draws(2)
        for i = 1, 5 do
            assert(first[i] == second[i])
            assert(first[i] >= 0 and first[i] < 1)
        end
        assert(first[1] ~= other[1])
    end,

    ["generator accepts zero and negative seeds"] = function()
        for _, seed in ipairs({ 0, -5, 2147483646, 2147483647 }) do
            local values = draws(seed)
            assert(values[1] ~= values[2], seed)
        end
    end,
}
