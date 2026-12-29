local animals = require("sim.animals")
local colonies = require("sim.colonies")
local food = require("sim.food")
local grid = require("sim.grid")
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

-- size is "small", "medium" or "large"; walls is "empty", "random" or "rooms"
function world.new(settings)
    local size = params.sizes[settings.size or "medium"]
    local width = settings.width or size.width
    local height = settings.height or size.height
    local state = {
        width = width,
        height = height,
        rng = rng.new(settings.seed),
        walls = {},
        wallCount = 0,
        food = {},
        foodGrid = grid.new(width, height, params.gridCell),
        animals = {},
    }
    mapgen[settings.walls or "empty"](state)
    food.scatter(state, settings.food or params.food.start)
    animals.scatter(state, "herbivore", settings.herbivores or 0)
    animals.scatter(state, "predator", settings.predators or 0)
    return state
end

function world.step(state)
    food.grow(state)
    animals.step(state)
    reproduction.step(state)
    colonies.stick(state)
end

return world
