local colonies = require("sim.colonies")
local grid = require("sim.grid")
local params = require("sim.params")
local rng = require("sim.rng")
local world = require("sim.world")

local function draws(seed)
    local generator, values = rng.new(seed), {}
    for i = 1, 5 do values[i] = rng.float(generator) end
    return values
end

local function run(state, seconds)
    for _ = 1, math.floor(seconds / params.step + 0.5) do world.step(state) end
end

local function distance(a, b)
    return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
end

local function assertSparse(food)
    for i = 1, #food do
        for j = i + 1, #food do
            assert(distance(food[i], food[j]) >= params.food.spacing, "plants are too close")
        end
    end
end

local function assertSame(a, b)
    assert(a.rng.state == b.rng.state)
    assert(#a.food == #b.food)
    for i = 1, #a.food do
        assert(a.food[i].x == b.food[i].x and a.food[i].y == b.food[i].y)
    end
end

local small = { seed = 3, width = 300, height = 200, food = 5 }

return {
    ["same seed gives the same world"] = function()
        local first = world.new({ seed = 11 })
        run(first, 30)
        local second = world.new({ seed = 11 })
        local other = world.new({ seed = 12 })
        for _ = 1, math.floor(30 / params.step + 0.5) do
            world.step(second)
            world.step(other)
        end
        assertSame(first, second)
        assert(first.rng.state ~= other.rng.state)
        assert(first.food[1].x ~= other.food[1].x)
    end,

    ["default world has the standard size and starting food"] = function()
        local state = world.new({ seed = 1 })
        assert(state.width == params.world.width and state.height == params.world.height)
        assert(#state.food == params.food.start)
        assertSparse(state.food)
    end,

    ["new plants grow next to existing ones"] = function()
        local state = world.new({ seed = 5, food = 1 })
        run(state, 300)
        assert(#state.food > 10, #state.food)
        for i = 2, #state.food do
            local nearest = math.huge
            for j = 1, i - 1 do
                nearest = math.min(nearest, distance(state.food[i], state.food[j]))
            end
            assert(nearest <= params.food.spread + 1e-9, nearest)
        end
    end,

    ["space limits food density"] = function()
        local state = world.new(small)
        run(state, 600)
        local full = #state.food
        run(state, 600)
        assert(full > 20, full)
        assert(#state.food - full <= full * 0.1, "food keeps growing")
        assertSparse(state.food)
        for _, plant in ipairs(state.food) do
            assert(plant.x >= 0 and plant.x <= small.width)
            assert(plant.y >= 0 and plant.y <= small.height)
        end
    end,

    ["food cannot be added on top of food or outside the world"] = function()
        local state = world.new({ seed = 1, food = 0 })
        assert(world.addFood(state, 100, 100))
        assert(not world.addFood(state, 101, 100))
        assert(not world.addFood(state, -1, 100))
        assert(not world.addFood(state, 100, state.height + 1))
        assert(#state.food == 1)
    end,

    ["eaten out food never comes back by itself"] = function()
        local state = world.new({ seed = 1, food = 0 })
        run(state, 120)
        assert(#state.food == 0)
    end,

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

    ["the food growth factor scales regrowth"] = function()
        local still = world.new({ seed = 4, food = 200 })
        local fast = world.new({ seed = 4, food = 200 })
        world.setFoodGrowth(still, 0)
        world.setFoodGrowth(fast, 3)
        local normal = world.new({ seed = 4, food = 200 })
        run(still, 5)
        run(normal, 5)
        run(fast, 5)
        assert(#still.food == 200)
        assert(#normal.food > 200 and #fast.food > #normal.food)
    end,

    ["a brush stamp adds inside its circle"] = function()
        local state = world.new({ seed = 4, food = 0 })
        world.sprinkle(state, "food", 500, 500, 40)
        world.sprinkle(state, "herbivore", 500, 500, 40)
        world.sprinkle(state, "predator", 500, 500, 40)
        assert(#state.food > 0 and #state.animals == 2)
        assertSparse(state.food)
        for _, list in ipairs({ state.food, state.animals }) do
            for _, item in ipairs(list) do
                assert(distance(item, { x = 500, y = 500 }) <= 40)
            end
        end
        assert(state.animals[1].species == "herbivore" and state.animals[2].species == "predator")
    end,

    ["removing takes only what reaches into the circle"] = function()
        local state = world.new({ seed = 4, food = 0 })
        world.addFood(state, 500, 500)
        world.addFood(state, 700, 500)
        local near = world.addAnimal(state, "herbivore", 520, 500)
        local far = world.addAnimal(state, "herbivore", 700, 520)
        colonies.bond(near, far)
        world.removeAt(state, 500, 500, 40)
        assert(#state.food == 1 and state.food[1].x == 700)
        assert(#state.animals == 1 and state.animals[1] == far and #far.bonds == 0)
        assert(world.addFood(state, 500, 500), "the removed plant still takes its place")
    end,
}
