local animals = require("sim.animals")
local colonies = require("sim.colonies")
local grid = require("sim.grid")
local params = require("sim.params")
local rng = require("sim.rng")
local walls = require("sim.walls")

local reproduction = {}

local function mutate(generator, species, genes)
    local mutation = params.mutation
    local result = {}
    for _, name in ipairs(params.species[species].genes) do
        local range = rng.float(generator) < mutation.jumpChance and mutation.jump or mutation.shift
        result[name] = genes[name] * (1 + (2 * rng.float(generator) - 1) * range)
    end
    return result
end

local function lineage(first, second)
    local result = { first.genes, second and second.genes }
    for i = 1, #first.ancestors do result[#result + 1] = first.ancestors[i] end
    for i = #result, params.ancestors + 1, -1 do result[i] = nil end
    return result
end

local function birth(world, parent, genes, energy, ancestors)
    genes = animals.clampGenes(parent.species, mutate(world.rng, parent.species, genes))
    -- a child bigger than its parent may have to step away from a wall
    local _, pushX, pushY = walls.overlap(world, parent.x, parent.y, genes.size)
    local child = animals.add(world, parent.species, parent.x + pushX, parent.y + pushY, genes)
    if not child then
        -- no room for the bigger body, so it is born no bigger than its parent
        genes.size = parent.genes.size
        child = animals.add(world, parent.species, parent.x, parent.y, genes)
    end
    child.energy = energy
    child.ancestors = ancestors
    return child
end

local function isAdult(animal)
    return animal.age >= params.species[animal.species].adultAge
end

local function divide(world, parent)
    parent.energy = parent.energy / 2
    local child = birth(world, parent, parent.genes, parent.energy, lineage(parent))
    if rng.float(world.rng) < child.genes.stickiness then colonies.keep(world, parent, child) end
end

local function exchange(world, first, second)
    local cost = params.species[first.species].exchangeCost
    first.energy = first.energy - cost
    second.energy = second.energy - cost
    local genes = {}
    for name, value in pairs(first.genes) do genes[name] = (value + second.genes[name]) / 2 end
    birth(world, first, genes, 2 * cost, lineage(first, second))
end

-- adults that can give their share and still have as much left
local function partners(world, count)
    local ready = {}
    local cells = grid.new(world.width, world.height, params.gridCell)
    for i = 1, count do
        local animal = world.animals[i]
        if isAdult(animal) and animal.energy >= 2 * params.species[animal.species].exchangeCost then
            ready[#ready + 1] = animal
            cells:insert(animal)
        end
    end
    return ready, cells
end

-- stops at the first partner in reach, whether or not they have a child this time
local function court(other, context)
    local animal, world, done = context.animal, context.world, context.done
    local reach = animal.genes.size + other.genes.size
    if done[other] or other.species ~= animal.species
        or (other.x - animal.x) ^ 2 + (other.y - animal.y) ^ 2 > reach * reach then
        return false
    end
    if rng.float(world.rng) < params.exchangeChance * params.step then
        done[other] = true
        exchange(world, animal, other)
    end
    return true
end

function reproduction.step(world)
    -- the count is fixed up front, so newborns wait for the next step
    local count = #world.animals
    for i = 1, count do
        local animal = world.animals[i]
        if isAdult(animal) and animal.energy >= params.species[animal.species].divideAt then
            divide(world, animal)
        end
    end

    local ready, cells = partners(world, count)
    local done = {}
    local context = { world = world, done = done }
    for _, animal in ipairs(ready) do
        if not done[animal] then
            done[animal] = true
            context.animal = animal
            cells:each(animal.x, animal.y, animal.genes.size + params.genes.size.max, court, context)
        end
    end
end

return reproduction
