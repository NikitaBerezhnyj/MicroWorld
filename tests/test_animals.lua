local params = require("sim.params")
local world = require("sim.world")

local function empty(seed)
    return world.new({ seed = seed or 1, width = 600, height = 400, food = 0 })
end

local function run(state, seconds)
    for _ = 1, math.floor(seconds / params.step + 0.5) do world.step(state) end
end

local function add(state, species, x, y, genes)
    return world.addAnimal(state, species, x or 300, y or 200, genes)
end

local function alive(state, animal)
    for _, other in ipairs(state.animals) do
        if other == animal then return true end
    end
    return false
end

local function spent(genes)
    local state = empty()
    local animal = add(state, "herbivore", nil, nil, genes)
    local before = animal.energy
    run(state, 5)
    return before - animal.energy
end

local still = { speed = 15, caution = 0 }

return {
    ["an animal without food starves before its time"] = function()
        local state = empty()
        local animal = add(state, "herbivore")
        animal.energy = 3
        run(state, 10)
        assert(not alive(state, animal))
        assert(animal.energy <= 0 and animal.age < animal.lifespan)
    end,

    ["a fed animal dies of old age"] = function()
        for species, kind in pairs(params.species) do
            local state = empty()
            local animal = add(state, species)
            assert(math.abs(animal.lifespan - kind.lifespan) <= kind.lifespan * kind.lifespanSpread)
            -- refilled below the division threshold, so it stays fed and alone
            local function live(seconds)
                for _ = 1, math.floor(seconds) do
                    animal.energy = kind.energy
                    run(state, 1)
                end
            end
            live(animal.lifespan - 1)
            assert(alive(state, animal), species)
            run(state, 3)
            assert(not alive(state, animal), species)
            assert(animal.energy > 0)
        end
    end,

    ["lifespan varies a little between animals"] = function()
        local state = empty()
        assert(add(state, "herbivore").lifespan ~= add(state, "herbivore").lifespan)
    end,

    ["a hungry herbivore walks to food and eats it"] = function()
        local state = empty()
        assert(world.addFood(state, 360, 200))
        local animal = add(state, "herbivore")
        animal.energy = 40
        run(state, 3)
        assert(#state.food == 0)
        assert(animal.energy > 40 + params.species.herbivore.meal / 2, animal.energy)
        assert(world.addFood(state, 360, 200), "eaten food still takes its place")
    end,

    ["one plant feeds only one herbivore"] = function()
        local state = empty()
        world.addFood(state, 300, 200)
        local first, second = add(state, "herbivore"), add(state, "herbivore")
        first.energy, second.energy = 40, 40
        run(state, params.step)
        assert(first.energy + second.energy < 80 + params.species.herbivore.meal)
        assert(first.energy > 40 and second.energy < 40)
    end,

    ["food out of sight is not found"] = function()
        local state = empty()
        world.addFood(state, 500, 200)
        local animal = add(state, "herbivore", 100, 200, { sight = 20, speed = 15 })
        animal.energy = 40
        run(state, params.step)
        assert(animal.energy < 40 and #state.food == 1)
    end,

    ["a sated herbivore leaves food alone"] = function()
        local state = empty()
        world.addFood(state, 300, 200)
        local animal = add(state, "herbivore")
        animal.energy = params.species.herbivore.full + 20
        run(state, 1)
        assert(#state.food == 1)
    end,

    ["a predator swallows only smaller prey"] = function()
        for _, case in ipairs({ { size = 6, eaten = true }, { size = 9 }, { size = 12 } }) do
            local state = empty()
            local prey = add(state, "herbivore", 310, 200, { size = case.size, caution = 0 })
            local predator = add(state, "predator", 300, 200, { size = 9 })
            run(state, 1)
            assert(alive(state, prey) == not case.eaten, case.size)
            assert((predator.energy > params.species.predator.energy) == (case.eaten == true), case.size)
        end
    end,

    ["one prey feeds only one predator"] = function()
        local state = empty()
        add(state, "herbivore", 300, 200, still)
        local first, second = add(state, "predator"), add(state, "predator")
        run(state, params.step)
        local start = params.species.predator.energy
        assert(first.energy > start and second.energy < start)
    end,

    ["a predator chases down prey in sight"] = function()
        local state = empty()
        local prey = add(state, "herbivore", 380, 200, still)
        add(state, "predator", 300, 200)
        run(state, 5)
        assert(not alive(state, prey))
    end,

    ["a sated predator does not hunt"] = function()
        local state = empty()
        local prey = add(state, "herbivore", 300, 200, still)
        local predator = add(state, "predator")
        predator.energy = params.species.predator.full + 20
        run(state, params.step)
        assert(alive(state, prey))
    end,

    ["a cautious herbivore flees a threat instead of eating"] = function()
        local state = empty()
        world.addFood(state, 285, 200)
        local prey = add(state, "herbivore", 300, 200, { caution = 60 })
        add(state, "predator", 260, 200, { speed = 15 })
        prey.energy = 40
        run(state, 0.5)
        assert(prey.x > 320, prey.x)
        assert(#state.food == 1)
    end,

    ["a herbivore ignores predators too small to eat it"] = function()
        local state = empty()
        world.addFood(state, 270, 200)
        local prey = add(state, "herbivore", 300, 200, { size = 12, caution = 60 })
        add(state, "predator", 340, 200, { size = 9, speed = 15 })
        prey.energy = 40
        run(state, 2)
        assert(#state.food == 0)
    end,

    ["speed costs energy"] = function()
        assert(spent({ speed = 80 }) > spent({ speed = 40 }))
    end,

    ["sight costs energy"] = function()
        assert(spent({ sight = 160 }) > spent({ sight = 60 }))
    end,

    ["size costs energy and slows down"] = function()
        assert(spent({ size = 12 }) > spent({ size = 6 }))
        local function travelled(size)
            local state = empty()
            local animal = add(state, "herbivore", nil, nil, { size = size })
            run(state, params.step)
            return math.sqrt((animal.x - 300) ^ 2 + (animal.y - 200) ^ 2)
        end
        assert(travelled(12) < travelled(6))
    end,

    ["genes stay within the limits"] = function()
        local state = empty()
        for _, value in ipairs({ -1000, 1000 }) do
            for species, kind in pairs(params.species) do
                local genes = {}
                for _, name in ipairs(kind.genes) do genes[name] = value end
                local animal = add(state, species, nil, nil, genes)
                for _, name in ipairs(kind.genes) do
                    local limit = params.genes[name]
                    assert(animal.genes[name] == (value < 0 and limit.min or limit.max), name)
                end
            end
        end
    end,

    ["only herbivores are cautious"] = function()
        local state = empty()
        assert(add(state, "herbivore").genes.caution)
        assert(not add(state, "predator").genes.caution)
    end,

    ["animals stay inside the world"] = function()
        local state = world.new({ seed = 2, width = 200, height = 150, food = 0, herbivores = 10 })
        assert(not world.addAnimal(state, "herbivore", -1, 10))
        for _ = 1, 600 do
            world.step(state)
            for _, animal in ipairs(state.animals) do
                assert(animal.x >= 0 and animal.x <= 200 and animal.y >= 0 and animal.y <= 150)
            end
        end
    end,

    ["same seed gives the same life"] = function()
        local settings = { seed = 9, herbivores = 60, predators = 8 }
        local first, second = world.new(settings), world.new(settings)
        run(first, 30)
        run(second, 30)
        assert(first.rng.state == second.rng.state)
        assert(#first.animals == #second.animals and #first.food == #second.food)
        for i, animal in ipairs(first.animals) do
            local twin = second.animals[i]
            assert(animal.x == twin.x and animal.y == twin.y and animal.energy == twin.energy)
        end
    end,
}
