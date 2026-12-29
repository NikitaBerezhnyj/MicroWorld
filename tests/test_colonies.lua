local colonies = require("sim.colonies")
local params = require("sim.params")
local world = require("sim.world")

local function empty(seed)
    return world.new({ seed = seed or 1, width = 600, height = 400, food = 0 })
end

local function run(state, seconds)
    for _ = 1, math.floor(seconds / params.step + 0.5) do world.step(state) end
end

local function with(values, key, value, body)
    local before = values[key]
    values[key] = value
    local ok, err = pcall(body)
    values[key] = before
    assert(ok, err)
end

local function add(state, species, x, y, genes)
    local set = { stickiness = 0 }
    for name, value in pairs(genes or {}) do set[name] = value end
    return world.addAnimal(state, species, x or 300, y or 200, set)
end

local still = { speed = 15, caution = 0 }

-- a row of touching cells, bonded end to end
local function chain(state, species, count, x, y, genes)
    local cells = {}
    for i = 1, count do
        local size = genes and genes.size or params.species[species].founder.size
        cells[i] = add(state, species, x + (i - 1) * 2 * size, y, genes)
        if i > 1 then colonies.bond(cells[i - 1], cells[i]) end
    end
    return cells
end

local function alive(state, animal)
    for _, other in ipairs(state.animals) do
        if other == animal then return true end
    end
    return false
end

local function size(animal)
    return #colonies.members(animal)
end

local function count(state)
    local result = 0
    for _, animal in ipairs(state.animals) do
        if #animal.bonds > 0 then result = result + 1 end
    end
    return result
end

return {
    ["touching sticky cells of one species cling together"] = function()
        with(params.colony, "stickChance", 1 / params.step, function()
            for species in pairs(params.species) do
                local state = empty()
                local first = add(state, species, 300, 200, { stickiness = 1 })
                add(state, species, 305, 200, { stickiness = 1 })
                add(state, species, 310, 200, { stickiness = 1 })
                run(state, params.step)
                assert(size(first) == 3, species)
                local bonds = 0
                for _, animal in ipairs(state.animals) do bonds = bonds + #animal.bonds end
                assert(bonds == 4, "bonds must form a tree: " .. bonds)
            end
        end)
    end,

    ["cells that are not sticky, apart or of another species stay alone"] = function()
        with(params.colony, "stickChance", 1 / params.step, function()
            local state = empty()
            add(state, "herbivore", 100, 100, { stickiness = 1, size = 12 })
            add(state, "predator", 100, 100, { stickiness = 1 })
            add(state, "herbivore", 300, 200, { stickiness = 1 })
            add(state, "herbivore", 300, 200)
            add(state, "herbivore", 500, 200, { stickiness = 1 })
            add(state, "herbivore", 540, 200, { stickiness = 1 })
            run(state, params.step)
            assert(count(state) == 0)
        end)
    end,

    ["a child stays in the colony by its stickiness"] = function()
        with(params.mutation, "shift", 0, function()
            with(params.mutation, "jump", 0, function()
                for species, kind in pairs(params.species) do
                    for _, stickiness in ipairs({ 0, 1 }) do
                        local state = empty()
                        local parent = add(state, species, 300, 200, { stickiness = stickiness })
                        parent.age, parent.energy = kind.adultAge, kind.divideAt + 10
                        world.step(state)
                        assert(size(parent) == 1 + stickiness, species)
                        local child = state.animals[2]
                        if stickiness == 1 then
                            local gap = math.sqrt((child.x - parent.x) ^ 2 + (child.y - parent.y) ^ 2)
                            assert(math.abs(gap - 2 * parent.genes.size) < 1e-6, gap)
                        end
                    end
                end
            end)
        end)
    end,

    ["a colony shares a meal between its hungry cells"] = function()
        local state = empty()
        world.addFood(state, 300, 200)
        local cells = chain(state, "herbivore", 3, 300, 200, still)
        cells[1].energy, cells[2].energy = 50, 50
        cells[3].energy = params.species.herbivore.full + 5
        run(state, params.step)
        local share = params.species.herbivore.meal / 2
        for i = 1, 2 do assert(math.abs(cells[i].energy - 50 - share) < 0.2, cells[i].energy) end
        assert(cells[3].energy < params.species.herbivore.full + 5)
    end,

    ["predators share their prey"] = function()
        local state = empty()
        add(state, "herbivore", 300, 200, still)
        local cells = chain(state, "predator", 2, 300, 200)
        run(state, params.step)
        local start = params.species.predator.energy
        assert(cells[1].energy > start and cells[2].energy > start)
        assert(math.abs(cells[1].energy - cells[2].energy) < 1e-9)
    end,

    ["the last hungry cell gets a whole meal and can divide"] = function()
        for species, kind in pairs(params.species) do
            local state = empty()
            local cells = chain(state, species, 3, 300, 200)
            cells[1].energy = kind.full - 1
            cells[2].energy, cells[3].energy = kind.full, kind.full
            local meal = kind.meal * (species == "predator" and params.genes.size.min or 1)
            colonies.feed(cells[1], meal)
            assert(cells[1].energy >= kind.divideAt, species)
        end
    end,

    ["a colony moves slower, as one body"] = function()
        for species in pairs(params.species) do
            local state = empty()
            local single = add(state, species, 100, 100)
            local cells = chain(state, species, 4, 300, 300)
            single.heading, cells[1].heading = 0, 0
            with(params, "wanderTurn", 0, function() run(state, 1) end)
            local alone, together = single.x - 100, cells[1].x - 300
            assert(math.abs(together - alone / (1 + 3 * params.colony.drag)) < 1e-6, species)
            for i = 2, 4 do
                assert(math.abs(cells[i].x - cells[i - 1].x - 2 * cells[i].genes.size) < 1e-6)
                assert(cells[i].y == cells[1].y)
            end
        end
    end,

    ["a colony keeps its shape at the edge of the world"] = function()
        local state = empty()
        local cells = chain(state, "herbivore", 4, 550, 200)
        cells[1].heading = 0
        for _ = 1, 300 do
            world.step(state)
            for i = 1, 4 do
                assert(cells[i].x >= 0 and cells[i].x <= state.width)
                if i > 1 then assert(math.abs(cells[i].x - cells[i - 1].x - 12) < 1e-6) end
            end
        end
    end,

    ["a large enough colony cannot be swallowed by a small predator"] = function()
        local state = empty()
        local cells = chain(state, "herbivore", params.colony.shield, 300, 200, still)
        local predator = add(state, "predator", 300, 200, { size = 9 })
        run(state, 3)
        for _, cell in ipairs(cells) do assert(alive(state, cell)) end
        assert(size(cells[1]) == params.colony.shield)
        assert(predator.energy < params.species.predator.energy)
    end,

    ["a smaller colony gives no protection"] = function()
        local state = empty()
        local cells = chain(state, "herbivore", params.colony.shield - 1, 300, 200, still)
        add(state, "predator", 300, 200)
        run(state, params.step)
        assert(not alive(state, cells[1]))
        assert(#cells[2].bonds == 0)
    end,

    ["a big predator tears a cell off the edge, then eats it"] = function()
        local state = empty()
        local cells = chain(state, "herbivore", 4, 300, 200, still)
        local predator = add(state, "predator", 290, 200, { size = 14 })
        run(state, params.step)
        assert(#cells[1].bonds == 0 and alive(state, cells[1]))
        assert(size(cells[2]) == 3)
        assert(predator.energy < params.species.predator.energy, "tearing is not a meal")
        run(state, 1)
        assert(not alive(state, cells[1]))
        assert(predator.energy > params.species.predator.energy)
    end,

    ["inner cells cannot be bitten"] = function()
        local state = empty()
        local cells = chain(state, "herbivore", 5, 300, 200)
        assert(colonies.bite(100, cells[1], 5) == "tear")
        for i = 2, 4 do assert(not colonies.bite(100, cells[i], 5)) end
    end,

    ["predators in a colony swallow bigger prey together"] = function()
        for _, together in ipairs({ false, true }) do
            local state = empty()
            local prey = add(state, "herbivore", 300, 200, { size = 12, speed = 15, caution = 0 })
            local first = add(state, "predator", 300, 200)
            local second = add(state, "predator", 300, 200)
            if together then colonies.bond(first, second) end
            run(state, params.step)
            assert(alive(state, prey) == not together)
        end
    end,

    ["predators in a colony break a protected colony together"] = function()
        for _, together in ipairs({ false, true }) do
            local state = empty()
            local prey = chain(state, "herbivore", 3, 300, 200, still)
            local first = add(state, "predator", 292, 200)
            local second = add(state, "predator", 292, 200)
            if together then colonies.bond(first, second) end
            run(state, params.step)
            assert((size(prey[2]) == 2) == together)
        end
    end,

    ["a herbivore colony flees only a predator that can hurt it"] = function()
        for _, case in ipairs({ { size = 9 }, { size = 14, flees = true } }) do
            local state = empty()
            local cells = chain(state, "herbivore", 3, 300, 200)
            add(state, "predator", 270, 200, { size = case.size, speed = 15 })
            cells[1].heading = math.pi / 2
            with(params, "wanderTurn", 0, function() run(state, params.step) end)
            assert((cells[1].x > 300) == (case.flees == true), case.size)
        end
    end,

    ["a starving cell lets go of the colony"] = function()
        for species, kind in pairs(params.species) do
            local state = empty()
            local cells = chain(state, species, 3, 300, 200)
            for _, cell in ipairs(cells) do cell.energy = kind.energy end
            cells[2].energy = kind.starving - 1
            run(state, params.step)
            assert(alive(state, cells[2]))
            for _, cell in ipairs(cells) do assert(#cell.bonds == 0, species) end
        end
    end,

    ["a hungry colony falls apart"] = function()
        with(params.colony, "stickChance", 1 / params.step, function()
            local state = empty()
            local cells = chain(state, "herbivore", 6, 200, 200, { stickiness = 1 })
            for _, cell in ipairs(cells) do cell.energy = params.species.herbivore.starving + 2 end
            run(state, 3)
            assert(#state.animals == 6 and count(state) == 0)
        end)
    end,

    ["a dead cell leaves no bonds behind"] = function()
        local state = empty()
        local cells = chain(state, "herbivore", 3, 300, 200)
        cells[2].age = cells[2].lifespan
        run(state, params.step)
        assert(not alive(state, cells[2]))
        assert(#cells[1].bonds == 0 and #cells[3].bonds == 0)
    end,

    ["same seed gives the same colonies"] = function()
        with(params.colony, "stickChance", 10, function()
            local settings = { seed = 6, herbivores = 100, predators = 10 }
            local first, second = world.new(settings), world.new(settings)
            for _, state in ipairs({ first, second }) do
                for _, animal in ipairs(state.animals) do animal.genes.stickiness = 1 end
            end
            run(first, 20)
            run(second, 20)
            assert(count(first) > 0, "no colonies formed")
            assert(first.rng.state == second.rng.state)
            assert(#first.animals == #second.animals and count(first) == count(second))
            for i, animal in ipairs(first.animals) do
                local twin = second.animals[i]
                assert(animal.x == twin.x and animal.energy == twin.energy)
                assert(#animal.bonds == #twin.bonds)
            end
        end)
    end,
}
