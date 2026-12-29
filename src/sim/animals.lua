local food = require("sim.food")
local grid = require("sim.grid")
local params = require("sim.params")
local rng = require("sim.rng")

local cos, sin, sqrt, atan2, min, max = math.cos, math.sin, math.sqrt, math.atan2, math.min, math.max

local animals = {}

function animals.clampGenes(species, genes)
    local kind = params.species[species]
    local result = {}
    for _, name in ipairs(kind.genes) do
        local limit = params.genes[name]
        result[name] = max(limit.min, min(limit.max, genes[name] or kind.founder[name]))
    end
    return result
end

-- genes that are not given take the founder values
function animals.add(world, species, x, y, genes)
    if x < 0 or y < 0 or x > world.width or y > world.height then
        return nil
    end
    local kind = params.species[species]
    local animal = {
        species = species,
        x = x,
        y = y,
        genes = animals.clampGenes(species, genes or {}),
        energy = kind.energy,
        age = 0,
        lifespan = kind.lifespan * (1 + (2 * rng.float(world.rng) - 1) * kind.lifespanSpread),
        heading = rng.float(world.rng) * 2 * math.pi,
        -- genes of earlier generations, newest first
        ancestors = {},
    }
    world.animals[#world.animals + 1] = animal
    return animal
end

function animals.scatter(world, species, count)
    for _ = 1, count do
        animals.add(world, species, rng.float(world.rng) * world.width, rng.float(world.rng) * world.height)
    end
end

local function nearest(cells, x, y, radius, accept)
    local best, bestDistance = nil, math.huge
    cells:each(x, y, radius, function(item)
        local distance = (item.x - x) ^ 2 + (item.y - y) ^ 2
        if distance < bestDistance and accept(item) then
            best, bestDistance = item, distance
        end
    end)
    return best
end

local function canSwallow(predator, prey)
    return prey.species == "herbivore" and prey.genes.size < predator.genes.size
end

-- returns the heading, how far it may go and what it is after
local function decide(world, cells, animal)
    local genes, x, y = animal.genes, animal.x, animal.y
    local herbivore = animal.species == "herbivore"

    if herbivore then
        local threat = nearest(cells, x, y, min(genes.caution, genes.sight), function(other)
            return other.species == "predator" and canSwallow(other, animal)
        end)
        if threat then
            return atan2(y - threat.y, x - threat.x), math.huge
        end
    end

    if animal.energy < params.species[animal.species].full then
        local target
        if herbivore then
            target = nearest(world.foodGrid, x, y, genes.sight, function() return true end)
        else
            target = nearest(cells, x, y, genes.sight, function(other)
                return canSwallow(animal, other)
            end)
        end
        if target then
            local dx, dy = target.x - x, target.y - y
            return atan2(dy, dx), sqrt(dx * dx + dy * dy), target
        end
    end

    local turn = (rng.float(world.rng) - 0.5) * params.wanderTurn * params.step
    return animal.heading + turn, math.huge
end

local function move(world, animal, reach)
    local genes = animal.genes
    local speed = genes.speed * sqrt(params.referenceSize / genes.size)
    local distance = min(reach, speed * params.step)
    local x = animal.x + cos(animal.heading) * distance
    local y = animal.y + sin(animal.heading) * distance
    animal.x = max(0, min(world.width, x))
    animal.y = max(0, min(world.height, y))
    -- turn back from the edge instead of pushing against it
    if animal.x ~= x then animal.heading = math.pi - animal.heading end
    if animal.y ~= y then animal.heading = -animal.heading end
end

local function upkeep(genes)
    local cost = params.cost
    return cost.base
        + cost.size * genes.size
        + cost.sight * genes.sight
        + cost.speed * genes.speed ^ 2 * genes.size / params.referenceSize
end

local function eat(world, animal, target)
    local herbivore = animal.species == "herbivore"
    local gone
    if herbivore then gone = target.removed else gone = target.eaten end
    local radius = animal.genes.size + (herbivore and params.food.radius or target.genes.size)
    if gone or (target.x - animal.x) ^ 2 + (target.y - animal.y) ^ 2 > radius * radius then
        return
    end
    local meal = params.species[animal.species].meal
    if herbivore then
        food.remove(world, target)
        animal.energy = animal.energy + meal
    else
        target.eaten = true
        animal.energy = animal.energy + meal * target.genes.size
    end
end

function animals.step(world)
    local list = world.animals
    local cells = grid.new(world.width, world.height, params.gridCell)
    for i = 1, #list do cells:insert(list[i]) end

    -- everyone decides from the same positions, whatever the list order
    local reaches, targets = {}, {}
    for i = 1, #list do
        list[i].heading, reaches[i], targets[i] = decide(world, cells, list[i])
    end
    for i = 1, #list do move(world, list[i], reaches[i]) end
    for i = 1, #list do
        if targets[i] and not list[i].eaten then eat(world, list[i], targets[i]) end
    end

    local alive = {}
    for i = 1, #list do
        local animal = list[i]
        animal.energy = animal.energy - upkeep(animal.genes) * params.step
        animal.age = animal.age + params.step
        if not animal.eaten and animal.energy > 0 and animal.age < animal.lifespan then
            alive[#alive + 1] = animal
        end
    end
    world.animals = alive
end

return animals
