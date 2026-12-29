local params = require("sim.params")
local world = require("sim.world")

local function empty(seed)
    return world.new({ seed = seed or 1, width = 2000, height = 2000, food = 0 })
end

local function adult(state, species, energy, x, y, genes)
    local animal = world.addAnimal(state, species, x or 1000, y or 1000, genes)
    animal.age = params.species[species].adultAge
    animal.energy = energy
    return animal
end

local function middle(species)
    local genes = {}
    for _, name in ipairs(params.species[species].genes) do
        genes[name] = (params.genes[name].min + params.genes[name].max) / 2
    end
    return genes
end

local function with(values, key, value, body)
    local before = values[key]
    values[key] = value
    local ok, err = pcall(body)
    values[key] = before
    assert(ok, err)
end

local function withoutMutation(body)
    with(params.mutation, "shift", 0, function()
        with(params.mutation, "jump", 0, body)
    end)
end

-- keeps a pair together and fed until they have a child
local function meet(state, first, second)
    local energy, other = first.energy, second.energy
    for _ = 1, 3000 do
        first.x, first.y, second.x, second.y = 1000, 1000, 1000, 1000
        first.energy, second.energy = energy, other
        world.step(state)
        if #state.animals > 2 then return state.animals[3] end
    end
end

-- one child for each of many parents standing too far apart to meet
local function offspring(species, genes)
    local state = empty()
    for i = 0, 399 do
        adult(state, species, params.species[species].divideAt + 1,
            50 + (i % 20) * 100, 50 + math.floor(i / 20) * 100, genes)
    end
    world.step(state)
    assert(#state.animals == 800, #state.animals)
    local children = {}
    for i = 401, 800 do children[#children + 1] = state.animals[i] end
    return children, state.animals[1].genes
end

return {
    ["division thresholds can be reached by eating"] = function()
        local smallestMeal = {
            herbivore = params.species.herbivore.meal,
            predator = params.species.predator.meal * params.genes.size.min,
        }
        for species, kind in pairs(params.species) do
            assert(kind.divideAt >= kind.full, species)
            assert(kind.divideAt < kind.full + smallestMeal[species], species)
        end
    end,

    ["division splits the energy in two"] = function()
        for species, kind in pairs(params.species) do
            local state = empty()
            local parent = adult(state, species, kind.divideAt + 10)
            world.step(state)
            assert(#state.animals == 2, species)
            local child = state.animals[2]
            assert(child.species == species and child.age == 0)
            assert(parent.age > kind.adultAge)
            assert(child.energy == parent.energy)
            local total = parent.energy + child.energy
            assert(total < kind.divideAt + 10 and total > kind.divideAt + 9, total)
        end
    end,

    ["the young and the hungry do not divide"] = function()
        local state = empty()
        local kind = params.species.herbivore
        adult(state, "herbivore", kind.divideAt + 10, 100, 100).age = 0
        adult(state, "herbivore", kind.divideAt - 1, 500, 500)
        world.step(state)
        assert(#state.animals == 2)
    end,

    ["an exchange child has the mean genes and both parents pay"] = function()
        withoutMutation(function()
            for species, kind in pairs(params.species) do
                local state = empty()
                local energy = 3 * kind.exchangeCost
                local first = adult(state, species, energy, nil, nil, { speed = 40, size = 6 })
                local second = adult(state, species, energy, nil, nil, { speed = 80, size = 10 })
                local child = assert(meet(state, first, second), species)
                assert(child.genes.speed == 60 and child.genes.size == 8, species)
                assert(child.energy == 2 * kind.exchangeCost)
                for _, parent in ipairs({ first, second }) do
                    local paid = energy - parent.energy
                    assert(paid >= kind.exchangeCost and paid < kind.exchangeCost + 1, paid)
                end
                assert(child.ancestors[1] == first.genes and child.ancestors[2] == second.genes)
            end
        end)
    end,

    ["only two adults of one species that can pay exchange genes"] = function()
        with(params, "exchangeChance", 1 / params.step, function()
            local cost = params.species.herbivore.exchangeCost
            for _, case in ipairs({
                { energy = 3 * cost, species = "predator" },
                { energy = 2 * cost - 1, species = "herbivore" },
                { energy = 3 * cost, species = "herbivore", young = true },
                { energy = 3 * cost, species = "herbivore", apart = 100 },
            }) do
                local state = empty()
                adult(state, "herbivore", 3 * cost, nil, nil, { size = 12, caution = 0 })
                local other = adult(state, case.species, case.energy, 1000 + (case.apart or 0), 1000)
                if case.young then other.age = 0 end
                world.step(state)
                assert(#state.animals == 2, #state.animals)
            end
        end)
    end,

    ["mutations are mostly small with rare jumps"] = function()
        local mutation = params.mutation
        for species, kind in pairs(params.species) do
            local children, parent = offspring(species, middle(species))
            local total, jumps, up, largest = 0, 0, 0, 0
            for _, child in ipairs(children) do
                for _, name in ipairs(kind.genes) do
                    local change = child.genes[name] / parent[name] - 1
                    total = total + 1
                    if change > 0 then up = up + 1 end
                    if math.abs(change) > mutation.shift + 1e-9 then jumps = jumps + 1 end
                    largest = math.max(largest, math.abs(change))
                end
            end
            assert(largest <= mutation.jump + 1e-9 and largest > mutation.jump / 2, largest)
            assert(jumps > 0 and jumps < total * 0.1, jumps / total)
            assert(up > total * 0.4 and up < total * 0.6, up / total)
        end
    end,

    ["children stay within the gene limits"] = function()
        for species, kind in pairs(params.species) do
            for _, bound in ipairs({ "min", "max" }) do
                local genes = {}
                for _, name in ipairs(kind.genes) do genes[name] = params.genes[name][bound] end
                for _, child in ipairs((offspring(species, genes))) do
                    for _, name in ipairs(kind.genes) do
                        local value, limit = child.genes[name], params.genes[name]
                        assert(value >= limit.min and value <= limit.max, name)
                    end
                end
            end
        end
    end,

    ["an animal remembers its last few ancestors"] = function()
        local state = empty()
        local animal = adult(state, "herbivore", 0)
        assert(#animal.ancestors == 0)
        local line = {}
        for _ = 1, params.ancestors + 2 do
            animal.age = params.species.herbivore.adultAge
            animal.energy = params.species.herbivore.divideAt + 10
            table.insert(line, 1, animal.genes)
            world.step(state)
            animal = state.animals[#state.animals]
        end
        assert(#animal.ancestors == params.ancestors)
        for i = 1, params.ancestors do assert(animal.ancestors[i] == line[i], i) end
    end,

    ["same seed gives the same births"] = function()
        local settings = { seed = 4, herbivores = 100, predators = 10 }
        local first, second = world.new(settings), world.new(settings)
        for _ = 1, math.floor(40 / params.step) do
            world.step(first)
            world.step(second)
        end
        local born = 0
        assert(first.rng.state == second.rng.state)
        assert(#first.animals == #second.animals)
        for i, animal in ipairs(first.animals) do
            local twin = second.animals[i]
            assert(animal.x == twin.x and animal.energy == twin.energy)
            for name, value in pairs(animal.genes) do assert(twin.genes[name] == value, name) end
            if #animal.ancestors > 0 then born = born + 1 end
        end
        assert(born > 0)
    end,
}
