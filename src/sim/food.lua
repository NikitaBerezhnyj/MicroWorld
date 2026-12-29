local params = require("sim.params")
local rng = require("sim.rng")
local walls = require("sim.walls")

local food = {}

local function any() return true end

function food.add(world, x, y)
    if x < 0 or y < 0 or x > world.width or y > world.height
        or walls.overlap(world, x, y, params.food.radius) > 0
        or world.foodGrid:each(x, y, params.food.spacing, any) then
        return nil
    end
    local plant = { x = x, y = y }
    world.food[#world.food + 1] = plant
    world.foodGrid:insert(plant)
    return plant
end

function food.remove(world, plant)
    for i = 1, #world.food do
        if world.food[i] == plant then
            table.remove(world.food, i)
            world.foodGrid:remove(plant)
            plant.removed = true
            return
        end
    end
end

function food.scatter(world, count)
    local attempts = count * 20
    while #world.food < count and attempts > 0 do
        food.add(world, rng.float(world.rng) * world.width, rng.float(world.rng) * world.height)
        attempts = attempts - 1
    end
end

function food.grow(world)
    local chance = params.food.growth * params.step
    local spacing, spread = params.food.spacing, params.food.spread
    -- the count is fixed up front, so a sprout cannot seed in the step it appears
    for i = 1, #world.food do
        if rng.float(world.rng) < chance then
            local parent = world.food[i]
            local angle = rng.float(world.rng) * 2 * math.pi
            local reach = spacing + rng.float(world.rng) * (spread - spacing)
            food.add(world, parent.x + math.cos(angle) * reach, parent.y + math.sin(angle) * reach)
        end
    end
end

return food
