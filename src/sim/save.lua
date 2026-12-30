local grid = require("sim.grid")
local history = require("sim.history")
local params = require("sim.params")

local ceil = math.ceil

-- the whole world as text and back
local save = {}

local HEADER = "MicroWorld 2"
local SETTINGS = { "seed", "width", "height", "food", "herbivores", "predators" }
local SAMPLE = { "food", "herbivore", "predator" }

local function checksum(text)
    local low, high = 1, 0
    for i = 1, #text do
        low = (low + text:byte(i)) % 65521
        high = (high + low) % 65521
    end
    return high * 65536 + low
end

function save.encode(state)
    local out = {}
    local function word(value) out[#out + 1] = value end
    -- 17 digits bring every double back unchanged
    local function number(value) word(value and ("%.17g"):format(value) or "-") end
    local function genes(species, values)
        for _, name in ipairs(params.species[species].genes) do number(values[name]) end
    end

    word(state.settings.walls)
    for _, name in ipairs(SETTINGS) do number(state.settings[name]) end
    number(state.width)
    number(state.height)
    number(state.rng.state)
    number(state.steps)
    number(state.foodGrowth)
    number(state.inhabited and 1)
    number(state.extinctAt)

    number(state.wallCount)
    for i = 0, ceil(state.width / params.wall.cell) * ceil(state.height / params.wall.cell) - 1 do
        if state.walls[i] then number(i) end
    end

    number(#state.food)
    for _, plant in ipairs(state.food) do
        number(plant.x)
        number(plant.y)
        number(plant.unripe)
    end

    local index = {}
    for i, animal in ipairs(state.animals) do index[animal] = i end
    number(#state.animals)
    for _, animal in ipairs(state.animals) do
        word(animal.species)
        number(animal.x)
        number(animal.y)
        number(animal.energy)
        number(animal.age)
        number(animal.lifespan)
        number(animal.heading)
        number(animal.digesting)
        number(animal.flight)
        number(animal.fright)
        genes(animal.species, animal.genes)
        number(#animal.ancestors)
        for _, ancestor in ipairs(animal.ancestors) do genes(animal.species, ancestor) end
        -- in order: it decides how a colony is walked through
        number(#animal.bonds)
        for _, other in ipairs(animal.bonds) do number(index[other]) end
    end

    number(state.history.interval)
    number(#state.history.samples)
    for _, sample in ipairs(state.history.samples) do
        for _, name in ipairs(SAMPLE) do number(sample[name]) end
    end

    local body = table.concat(out, " ")
    return ("%s %d %d\n%s"):format(HEADER, #body, checksum(body), body)
end

local function parse(body)
    local nextWord = body:gmatch("%S+")
    local function word() return nextWord() or error("the save ends too early") end
    local function optional()
        local text = word()
        if text == "-" then return nil end
        return tonumber(text) or error("not a number: " .. text)
    end
    local function number() return optional() or error("a number is missing") end
    local function genes(species)
        local result = {}
        for _, name in ipairs(params.species[species].genes) do result[name] = number() end
        return result
    end

    local state = { settings = { walls = word() }, walls = {}, food = {}, animals = {} }
    for _, name in ipairs(SETTINGS) do state.settings[name] = number() end
    state.width, state.height = number(), number()
    state.rng = { state = number() }
    state.steps = number()
    state.foodGrowth = number()
    state.inhabited = optional() and true
    state.extinctAt = optional()

    state.wallCount = number()
    for _ = 1, state.wallCount do state.walls[number()] = true end

    state.foodGrid = grid.new(state.width, state.height, params.gridCell)
    for i = 1, number() do
        local plant = { x = number(), y = number() }
        plant.unripe = optional()
        state.food[i] = plant
        state.foodGrid:insert(plant)
    end

    local bonds = {}
    for i = 1, number() do
        local species = word()
        local animal = { species = species, x = number(), y = number() }
        animal.energy, animal.age, animal.lifespan = number(), number(), number()
        animal.heading = number()
        animal.digesting = optional()
        animal.flight, animal.fright = optional(), optional()
        animal.genes = genes(species)
        animal.ancestors = {}
        for j = 1, number() do animal.ancestors[j] = genes(species) end
        bonds[i] = {}
        for j = 1, number() do bonds[i][j] = number() end
        state.animals[i] = animal
    end
    for i, animal in ipairs(state.animals) do
        animal.bonds = {}
        for j, other in ipairs(bonds[i]) do
            animal.bonds[j] = state.animals[other] or error("a bond to nobody")
        end
    end

    state.history = history.new()
    state.history.interval = number()
    for i = 1, number() do
        local sample = {}
        for _, name in ipairs(SAMPLE) do sample[name] = number() end
        state.history.samples[i] = sample
    end
    return state
end

-- the world, or nil when the text is not a whole save of this version
function save.decode(text)
    local length, sum, start = text:match("^" .. HEADER .. " (%d+) (%d+)\n()")
    if not length then return nil end
    local body = text:sub(start)
    if #body ~= tonumber(length) or checksum(body) ~= tonumber(sum) then return nil end
    local ok, state = pcall(parse, body)
    return ok and state or nil
end

return save
