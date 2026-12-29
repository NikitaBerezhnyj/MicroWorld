local animals = require("sim.animals")
local colonies = require("sim.colonies")
local food = require("sim.food")
local grid = require("sim.grid")
local params = require("sim.params")
local reproduction = require("sim.reproduction")
local rng = require("sim.rng")

local world = {}

world.addFood = food.add
world.addAnimal = animals.add

function world.new(settings)
    local width = settings.width or params.world.width
    local height = settings.height or params.world.height
    local state = {
        width = width,
        height = height,
        rng = rng.new(settings.seed),
        food = {},
        foodGrid = grid.new(width, height, params.gridCell),
        animals = {},
    }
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
