local food = require("sim.food")
local grid = require("sim.grid")
local params = require("sim.params")
local rng = require("sim.rng")

local world = {}

world.addFood = food.add

function world.new(settings)
    local width = settings.width or params.world.width
    local height = settings.height or params.world.height
    local state = {
        width = width,
        height = height,
        rng = rng.new(settings.seed),
        food = {},
        foodGrid = grid.new(width, height, params.gridCell),
    }
    food.scatter(state, settings.food or params.food.start)
    return state
end

function world.step(state)
    food.grow(state)
end

return world
