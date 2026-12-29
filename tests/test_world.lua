local grid = require("sim.grid")
local rng = require("sim.rng")

local function draws(seed)
    local generator, values = rng.new(seed), {}
    for i = 1, 5 do values[i] = rng.float(generator) end
    return values
end

return {
    ["grid finds the same neighbours as a full scan"] = function()
        local generator, items = rng.new(7), {}
        local cells = grid.new(500, 300, 64)
        local function add(x, y)
            items[#items + 1] = { x = x, y = y }
            cells:insert(items[#items])
        end
        add(0, 0)
        add(500, 300)
        for _ = 1, 300 do add(rng.float(generator) * 500, rng.float(generator) * 300) end

        for _, query in ipairs({ { 0, 0, 40 }, { 500, 300, 90 }, { 250, 150, 130 }, { 64, 64, 10 } }) do
            local x, y, radius = unpack(query)
            local found = {}
            cells:each(x, y, radius, function(item)
                assert(not found[item], "visited twice")
                found[item] = true
            end)
            for _, item in ipairs(items) do
                local near = (item.x - x) ^ 2 + (item.y - y) ^ 2 <= radius ^ 2
                assert(near == (found[item] == true))
            end
        end
    end,

    ["grid stops at the first accepted neighbour"] = function()
        local cells, visits = grid.new(100, 100, 10), 0
        cells:insert({ x = 5, y = 5 })
        cells:insert({ x = 50, y = 50 })
        assert(cells:each(50, 50, 100, function()
            visits = visits + 1
            return true
        end))
        assert(visits == 1)
    end,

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
