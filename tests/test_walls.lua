local colonies = require("sim.colonies")
local params = require("sim.params")
local walls = require("sim.walls")
local world = require("sim.world")

local CELL = params.wall.cell

local function empty()
    return world.new({ seed = 1, width = 600, height = 400, food = 0 })
end

local function run(state, seconds, check)
    for _ = 1, math.floor(seconds / params.step + 0.5) do
        world.step(state)
        if check then check() end
    end
end

local function with(values, key, value, body)
    local before = values[key]
    values[key] = value
    local ok, err = pcall(body)
    values[key] = before
    assert(ok, err)
end

local function add(state, species, x, y, genes)
    local set = { stickiness = 0, caution = 0 }
    for name, value in pairs(genes or {}) do set[name] = value end
    return assert(world.addAnimal(state, species, x, y, set))
end

-- a wall one cell thick at x = 300..320, with an optional one-cell gap at y = 200..220
local function barrier(state, gap)
    for y = 0, state.height - 1, CELL do
        if not (gap and y == 200) then assert(world.setWall(state, 300, y, true)) end
    end
end

local function assertClear(state)
    for _, animal in ipairs(state.animals) do
        local depth = walls.overlap(state, animal.x, animal.y, animal.genes.size)
        assert(depth == 0, "an animal is " .. depth .. " deep in a wall")
    end
end

return {
    ["walls block movement but not sight"] = function()
        local state = empty()
        barrier(state)
        local plant = assert(world.addFood(state, 340, 200))
        local animal = add(state, "herbivore", 280, 200)
        run(state, 10, function()
            assertClear(state)
            assert(animal.x < 300)
        end)
        assert(not plant.removed)
        assert(animal.x > 290, "it should press towards the food it sees")
    end,

    ["no animal or colony gets through a solid wall"] = function()
        local state = empty()
        barrier(state)
        for i = 1, 20 do
            add(state, "herbivore", 250, i * 18, { speed = 110, size = 4 })
        end
        local previous
        for i = 1, 4 do
            local cell = add(state, "herbivore", 200 - i * 12, 200)
            if previous then colonies.bond(previous, cell) end
            previous = cell
        end
        run(state, 30, function()
            assertClear(state)
            for _, animal in ipairs(state.animals) do assert(animal.x < 300) end
        end)
    end,

    ["a narrow gap lets only the small through"] = function()
        for _, size in ipairs({ 4, 6, 10, 11, 14 }) do
            local state = empty()
            barrier(state, true)
            assert(world.addFood(state, 360, 210))
            -- off the centre of the gap, so the edges have to guide it in
            local animal = add(state, "herbivore", 280, size <= 6 and 205 or 210, { size = size, sight = 200 })
            run(state, 6, function() assertClear(state) end)
            assert((animal.x > 320) == (size <= CELL / 2), size .. " ended at " .. animal.x)
            assert((#state.food == 0) == (size <= CELL / 2), size)
        end
    end,

    ["nothing is put into a wall"] = function()
        local state = empty()
        barrier(state)
        assert(not world.addFood(state, 310, 100))
        assert(not world.addFood(state, 298, 100))
        assert(not world.addAnimal(state, "herbivore", 310, 100))
        assert(not world.addAnimal(state, "predator", 295, 100))
    end,

    ["painting removes food and spares animals, erasing frees the cell"] = function()
        local state = empty()
        assert(world.addFood(state, 310, 210))
        add(state, "herbivore", 100, 100)
        assert(world.setWall(state, 310, 210, true))
        assert(#state.food == 0 and state.wallCount == 1)
        assert(not world.setWall(state, 105, 100, true))
        assert(state.wallCount == 1)
        assert(world.setWall(state, 310, 210, false))
        assert(state.wallCount == 0 and world.addFood(state, 310, 210))
        assert(not world.setWall(state, -1, 0, true))
    end,

    ["a child bigger than its parent is not born into a wall"] = function()
        with(params.mutation, "jump", 0, function()
            with(params.mutation, "shift", 0.3, function()
                for _, stickiness in ipairs({ 0, 1 }) do
                    for seed = 1, 20 do
                        local state = world.new({ seed = seed, width = 600, height = 400, food = 0 })
                        barrier(state, true)
                        for _, spot in ipairs({ { 290, 100 }, { 310, 210 } }) do
                            local parent = add(state, "herbivore", spot[1], spot[2],
                                { size = 10, stickiness = stickiness })
                            parent.age = params.species.herbivore.adultAge
                            parent.energy = params.species.herbivore.divideAt + 10
                        end
                        world.step(state)
                        assert(#state.animals == 4)
                        assertClear(state)
                    end
                end
            end)
        end)
    end,
}
