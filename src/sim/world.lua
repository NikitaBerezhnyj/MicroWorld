local animals = require("sim.animals")
local colonies = require("sim.colonies")
local food = require("sim.food")
local grid = require("sim.grid")
local history = require("sim.history")
local mapgen = require("sim.mapgen")
local params = require("sim.params")
local reproduction = require("sim.reproduction")
local rng = require("sim.rng")
local walls = require("sim.walls")

local world = {}

world.addFood = food.add
world.addAnimal = animals.add

-- paints or erases the wall cell at a point; a wall never goes over an animal
function world.setWall(state, x, y, present)
    if x < 0 or y < 0 or x >= state.width or y >= state.height then return false end
    local column, row = walls.cellAt(state, x, y)
    local before = walls.has(state, column, row)
    walls.set(state, column, row, present)
    if not present or before then return true end
    for _, animal in ipairs(state.animals) do
        if walls.overlap(state, animal.x, animal.y, animal.genes.size) > 0 then
            walls.set(state, column, row, false)
            return false
        end
    end
    for i = #state.food, 1, -1 do
        local plant = state.food[i]
        if walls.overlap(state, plant.x, plant.y, params.food.radius) > 0 then
            food.remove(state, plant)
        end
    end
    return true
end

local function scattered(state, x, y, radius)
    local angle = rng.float(state.rng) * 2 * math.pi
    -- the root spreads the points evenly over the disc
    local reach = math.sqrt(rng.float(state.rng)) * radius
    return x + math.cos(angle) * reach, y + math.sin(angle) * reach
end

-- one stamp of the player's brush; kind is "food", "herbivore" or "predator"
function world.sprinkle(state, kind, x, y, radius)
    local plant = kind == "food"
    for _ = 1, params.brush.attempts do
        local px, py = scattered(state, x, y, radius)
        if plant then
            food.add(state, px, py)
        elseif animals.add(state, kind, px, py) then
            return
        end
    end
end

local function within(item, x, y, radius)
    return (item.x - x) ^ 2 + (item.y - y) ^ 2 <= radius * radius
end

-- takes away every plant and animal that reaches into the circle
function world.removeAt(state, x, y, radius)
    for i = #state.food, 1, -1 do
        local plant = state.food[i]
        if within(plant, x, y, radius + params.food.radius) then food.remove(state, plant) end
    end
    local kept = {}
    for _, animal in ipairs(state.animals) do
        if within(animal, x, y, radius + animal.genes.size) then
            colonies.detach(animal)
        else
            kept[#kept + 1] = animal
        end
    end
    state.animals = kept
end

-- a multiplier of the food growth rate
function world.setFoodGrowth(state, factor)
    state.foodGrowth = math.max(0, factor)
end

-- size is "small", "medium" or "large"; walls is "empty", "random" or "rooms"
function world.new(settings)
    local size = params.sizes[settings.size or "medium"]
    local width = settings.width or size.width
    local height = settings.height or size.height
    -- enough to make the same world again
    local made = {
        seed = settings.seed,
        walls = settings.walls or "empty",
        width = width,
        height = height,
        food = settings.food or params.food.start,
        herbivores = settings.herbivores or 0,
        predators = settings.predators or 0,
    }
    local state = {
        settings = made,
        width = width,
        height = height,
        rng = rng.new(settings.seed),
        walls = {},
        wallCount = 0,
        food = {},
        foodGrid = grid.new(width, height, params.gridCell),
        foodGrowth = 1,
        animals = {},
        steps = 0,
        history = history.new(),
    }
    mapgen[made.walls](state)
    food.scatter(state, made.food)
    animals.scatter(state, "herbivore", made.herbivores)
    animals.scatter(state, "predator", made.predators)
    history.record(state)
    return state
end

function world.step(state)
    food.grow(state)
    animals.step(state)
    reproduction.step(state)
    colonies.stick(state)
    state.steps = state.steps + 1
    if #state.animals > 0 then
        state.extinctAt = nil
    elseif state.inhabited then
        state.extinctAt = state.extinctAt or state.steps
    end
    history.record(state)
end

return world
