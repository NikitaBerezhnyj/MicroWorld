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

-- counts the separate areas a body of this radius can move around in
local function regions(state, radius)
    local step = CELL / 2
    local columns, rows = state.width / step - 1, state.height / step - 1
    local seen, count = {}, 0
    local function free(column, row)
        return column >= 0 and row >= 0 and column <= columns and row <= rows
            and not seen[row * (columns + 1) + column]
            and walls.overlap(state, column * step + step, row * step + step, radius) == 0
    end
    for row = 0, rows do
        for column = 0, columns do
            if free(column, row) then
                count = count + 1
                local queue = { { column, row } }
                seen[row * (columns + 1) + column] = true
                local i = 1
                while queue[i] do
                    local c, r = queue[i][1], queue[i][2]
                    for _, next in ipairs({ { c - 1, r }, { c + 1, r }, { c, r - 1 }, { c, r + 1 } }) do
                        if free(next[1], next[2]) then
                            seen[next[2] * (columns + 1) + next[1]] = true
                            queue[#queue + 1] = next
                        end
                    end
                    i = i + 1
                end
            end
        end
    end
    return count
end

local function snapshot(state)
    local result = { state.rng.state, state.width, state.height, state.wallCount }
    local columns, rows = walls.cellAt(state, state.width - 1, state.height - 1)
    for row = 0, rows do
        for column = 0, columns do
            if walls.has(state, column, row) then result[#result + 1] = column .. ":" .. row end
        end
    end
    for _, list in ipairs({ state.food, state.animals }) do
        for _, item in ipairs(list) do
            result[#result + 1] = ("%.17g,%.17g,%.17g"):format(item.x, item.y, item.energy or 0)
        end
    end
    return table.concat(result, " ")
end

return {
    ["food behind a wall is passed over for food within reach"] = function()
        local state = empty()
        barrier(state)
        local hidden = assert(world.addFood(state, 340, 200))
        local open = assert(world.addFood(state, 180, 200))
        local animal = add(state, "herbivore", 280, 200, { sight = 200 })
        run(state, 6, function() assertClear(state) end)
        assert(open.removed and not hidden.removed)
        assert(animal.x < 300)
    end,

    ["a colony passes over food that would drag a cell into a wall"] = function()
        local state = empty()
        for y = 220, 380, CELL do assert(world.setWall(state, 300, y, true)) end
        local hidden = assert(world.addFood(state, 340, 205))
        local open = assert(world.addFood(state, 180, 205))
        local first = add(state, "herbivore", 280, 205, { sight = 200 })
        local second = add(state, "herbivore", 280, 225, { sight = 15 })
        colonies.bond(first, second)
        run(state, 1)
        assert(first.x < 280 and not hidden.removed and not open.removed)
    end,

    ["a herbivore flees along a wall instead of into it"] = function()
        local state = empty()
        barrier(state)
        local animal = add(state, "herbivore", 290, 200, { caution = 120, sight = 200 })
        local predator = add(state, "predator", 230, 195, { speed = 15, sight = 15 })
        run(state, 1, function() assertClear(state) end)
        assert(math.abs(animal.y - 200) > 20, "it should have slipped sideways, y = " .. animal.y)
        assert((animal.x - predator.x) ^ 2 + (animal.y - predator.y) ^ 2 > 60 ^ 2)
    end,

    ["a chased herbivore does not twitch at the edge of its caution"] = function()
        local state = empty()
        assert(world.addFood(state, 100, 200))
        local animal = add(state, "herbivore", 300, 200, { caution = 60, sight = 250 })
        add(state, "predator", 235, 200, { speed = 15, sight = 15 })
        local heading, turns = animal.heading, 0
        run(state, 4, function()
            if math.abs((animal.heading - heading + math.pi) % (2 * math.pi) - math.pi) > 1 then turns = turns + 1 end
            heading = animal.heading
        end)
        assert(turns <= 8, turns .. " sharp turns")
    end,

    ["a predator goes after the prey it can reach"] = function()
        local state = empty()
        barrier(state)
        local hidden = add(state, "herbivore", 340, 200, { size = 4, speed = 15 })
        local open = add(state, "herbivore", 180, 200, { size = 4, speed = 15 })
        local predator = add(state, "predator", 280, 200, { sight = 200 })
        predator.energy = params.species.predator.full - 1
        world.step(state)
        assert(predator.x < 280 and not hidden.eaten and not open.eaten)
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
            -- off the centre of the gap, with a straight way to the food still clear
            local animal = add(state, "herbivore", 280, size <= 6 and 205 or 210, { size = size, sight = 200 })
            run(state, 6, function() assertClear(state) end)
            assert((animal.x > 320) == (size <= CELL / 2), size .. " ended at " .. animal.x)
            assert((#state.food == 0) == (size <= CELL / 2), size)
        end
    end,

    ["a wall at one edge does not reach over to the other"] = function()
        local state = empty()
        assert(world.setWall(state, 0, 220, true))
        assert(walls.overlap(state, state.width - 5, 210, 10) == 0)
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

    ["every chamber can be reached by small animals only"] = function()
        for size in pairs(params.sizes) do
            for seed = 1, 3 do
                local state = world.new({ seed = seed, size = size, walls = "rooms", food = 0 })
                assert(regions(state, params.species.herbivore.founder.size) == 1, size .. " " .. seed)
                assert(regions(state, params.genes.size.max) >= 8, size .. " " .. seed)
            end
        end
    end,

    ["there are three sizes and the medium one is the default"] = function()
        local areas = {}
        for _, name in ipairs({ "small", "medium", "large" }) do
            local state = world.new({ seed = 1, size = name, food = 0 })
            assert(state.wallCount == 0)
            areas[#areas + 1] = state.width * state.height
        end
        assert(areas[1] < areas[2] and areas[2] < areas[3])
        local state = world.new({ seed = 1 })
        assert(state.width * state.height == areas[2])
        assert(math.abs(areas[2] / (1280 * 720) - 3) < 0.1)
    end,

    ["random walls cover a small part of the world"] = function()
        local state = world.new({ seed = 2, walls = "random", food = 0 })
        local share = state.wallCount * CELL * CELL / (state.width * state.height)
        assert(share > 0.05 and share < 0.12, share)
    end,

    ["a new world has the asked counts, all clear of walls"] = function()
        for _, kind in ipairs({ "empty", "random", "rooms" }) do
            local state = world.new({ seed = 4, walls = kind, food = 200, herbivores = 80, predators = 12 })
            local count = { herbivore = 0, predator = 0 }
            for _, animal in ipairs(state.animals) do count[animal.species] = count[animal.species] + 1 end
            assert(#state.food == 200 and count.herbivore == 80 and count.predator == 12, kind)
            assertClear(state)
            for _, plant in ipairs(state.food) do
                assert(walls.overlap(state, plant.x, plant.y, params.food.radius) == 0)
            end
        end
    end,

    ["same seed and settings give the same world"] = function()
        for _, kind in ipairs({ "empty", "random", "rooms" }) do
            local settings = { seed = 9, size = "small", walls = kind, herbivores = 60, predators = 6 }
            local first, second = world.new(settings), world.new(settings)
            assert(snapshot(first) == snapshot(second), kind)
            run(first, 20, function() assertClear(first) end)
            run(second, 20)
            assert(snapshot(first) == snapshot(second), kind)
            if kind ~= "empty" then
                settings.seed, settings.herbivores, settings.predators = 10, 0, 0
                local other = world.new(settings)
                local same = true
                for row = 0, 35 do
                    for column = 0, 63 do
                        same = same and walls.has(other, column, row) == walls.has(second, column, row)
                    end
                end
                assert(not same, kind .. " walls ignore the seed")
            end
        end
    end,
}
