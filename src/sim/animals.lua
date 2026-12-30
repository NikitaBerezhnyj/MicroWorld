local colonies = require("sim.colonies")
local food = require("sim.food")
local grid = require("sim.grid")
local params = require("sim.params")
local rng = require("sim.rng")
local walls = require("sim.walls")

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
    genes = animals.clampGenes(species, genes or {})
    if walls.overlap(world, x, y, genes.size) > 0 then
        return nil
    end
    local animal = {
        species = species,
        x = x,
        y = y,
        genes = genes,
        energy = kind.energy,
        age = 0,
        lifespan = kind.lifespan * (1 + (2 * rng.float(world.rng) - 1) * kind.lifespanSpread),
        heading = rng.float(world.rng) * 2 * math.pi,
        -- genes of earlier generations, newest first
        ancestors = {},
        -- cells of the colony this one clings to
        bonds = {},
    }
    world.animals[#world.animals + 1] = animal
    world.inhabited = true
    return animal
end

function animals.scatter(world, species, count)
    local attempts, added = count * 20, 0
    while added < count and attempts > 0 do
        local animal = animals.add(world, species, rng.float(world.rng) * world.width, rng.float(world.rng) * world.height)
        if animal then
            -- founders of one age would all die of it at once
            animal.age = rng.float(world.rng) * animal.lifespan
            added = added + 1
        end
        attempts = attempts - 1
    end
end

-- every solitary animal and every colony is one group that moves as a whole
local function gather(list)
    local groups, groupOf = {}, {}
    for i = 1, #list do
        if not groupOf[list[i]] then
            local group = { cells = colonies.members(list[i]), strength = 0 }
            for _, cell in ipairs(group.cells) do
                groupOf[cell] = group
                group.strength = group.strength + cell.genes.size
            end
            groups[#groups + 1] = group
        end
    end
    return groups, groupOf
end

local function attack(groupOf, predator, prey)
    return colonies.bite(groupOf[predator].strength, prey, #groupOf[prey].cells)
end

local function threatens(other, context)
    return other.species == "predator" and attack(context.groupOf, other, context.animal) ~= nil
end

local function canReach(context, target, targetRadius)
    local animal = context.animal
    local dx, dy = target.x - animal.x, target.y - animal.y
    local reach = animal.genes.size + targetRadius
    -- a colony moves as one, so every cell needs the same way clear
    for _, cell in ipairs(context.groupOf[animal].cells) do
        if not walls.reaches(context.world, cell.x, cell.y, cell.x + dx, cell.y + dy, cell.genes.size, reach) then
            return false
        end
    end
    return true
end

local function isPrey(other, context)
    return attack(context.groupOf, context.animal, other) ~= nil and canReach(context, other, other.genes.size)
end

-- the nearest predator that any herbivore of the group has reason to run from
local function threatTo(cells, context, group)
    local from, threat, best = nil, nil, math.huge
    for _, animal in ipairs(group.cells) do
        local genes = animal.genes
        context.animal = animal
        local found, distance = cells:nearest(animal.x, animal.y, min(genes.caution, genes.sight), threatens, context)
        if distance < best then from, threat, best = animal, found, distance end
    end
    return from, threat
end

local function isMeal(plant, context)
    return not plant.unripe and canReach(context, plant, params.food.radius)
end

local function targetOf(world, cells, context, animal)
    context.animal = animal
    if animal.species == "herbivore" then
        return world.foodGrid:nearest(animal.x, animal.y, animal.genes.sight, isMeal, context)
    end
    return cells:nearest(animal.x, animal.y, animal.genes.sight, isPrey, context)
end

local function isOpen(world, group, dx, dy)
    for _, cell in ipairs(group.cells) do
        local x, y = cell.x + dx, cell.y + dy
        if x < 0 or y < 0 or x > world.width or y > world.height
            or not walls.reaches(world, cell.x, cell.y, x, y, cell.genes.size, 0) then
            return false
        end
    end
    return true
end

-- the open direction closest to straight away from the threat
local function escape(world, group, away)
    -- the side it already turned to goes first, or it would dither between the two
    local side = sin(group.cells[1].heading - away) < 0 and -1 or 1
    for turn = 0, 5 do
        for _, direction in ipairs({ side, -side }) do
            local heading = away + direction * turn * math.pi / 6
            if isOpen(world, group, cos(heading) * params.fleeLookahead, sin(heading) * params.fleeLookahead) then
                return heading
            end
        end
    end
    return away
end

-- the heading of a frightened group, or nil when it is calm
local function flight(world, cells, context, group)
    local lead = group.cells[1]
    local from, threat = threatTo(cells, context, group)
    local heading, fright = lead.flight, lead.fright
    if threat then
        local away = atan2(from.y - threat.y, from.x - threat.x)
        -- holding the course while it still leads away keeps the group from twitching
        if not heading or cos(heading - away) < 0.5
            or not isOpen(world, group, cos(heading) * params.fleeLookahead, sin(heading) * params.fleeLookahead) then
            heading = escape(world, group, away)
        end
        fright = params.fleeMemory
    elseif fright and fright > params.step then
        fright = fright - params.step
        if not isOpen(world, group, cos(heading) * params.fleeLookahead, sin(heading) * params.fleeLookahead) then
            heading = escape(world, group, heading)
        end
    else
        heading, fright = nil, nil
    end
    for _, animal in ipairs(group.cells) do animal.flight, animal.fright = heading, fright end
    return heading
end

-- returns the heading and how far the group may go; fills in what each cell is after
local function decide(world, cells, context, group, targets)
    local first = group.cells[1]
    if first.species == "herbivore" then
        local heading = flight(world, cells, context, group)
        if heading then return heading, math.huge end
    end

    local heading, best = nil, math.huge
    for _, animal in ipairs(group.cells) do
        if animal.energy < params.species[animal.species].full and not animal.digesting then
            local target, distance = targetOf(world, cells, context, animal)
            targets[animal] = target
            if distance < best then
                heading, best = atan2(target.y - animal.y, target.x - animal.x), distance
            end
        end
    end
    if heading then return heading, sqrt(best) end

    local turn = (rng.float(world.rng) - 0.5) * params.wanderTurn * params.step
    return first.heading + turn, math.huge
end

local function move(world, group, heading, reach)
    local speed, left, top, right, bottom = 0, math.huge, math.huge, 0, 0
    for _, animal in ipairs(group.cells) do
        speed = speed + animal.genes.speed * sqrt(params.referenceSize / animal.genes.size)
        left, right = min(left, animal.x), max(right, animal.x)
        top, bottom = min(top, animal.y), max(bottom, animal.y)
    end
    local count = #group.cells
    speed = speed / count / (1 + params.colony.drag * (count - 1))
    local distance = min(reach, speed * params.step)
    local dx, dy = cos(heading) * distance, sin(heading) * distance
    local clampedX = max(-left, min(world.width - right, dx))
    local clampedY = max(-top, min(world.height - bottom, dy))
    -- turn back from the edge instead of pushing against it
    if clampedX ~= dx then heading = math.pi - heading end
    if clampedY ~= dy then heading = -heading end
    if world.wallCount > 0 and distance > 0 then
        local x, y = walls.slide(world, group.cells, clampedX, clampedY,
            -left, world.width - right, -top, world.height - bottom)
        if x * x + y * y < (0.3 * distance) ^ 2 then
            heading = heading + math.pi + (rng.float(world.rng) - 0.5) * math.pi
        elseif x ~= clampedX or y ~= clampedY then
            heading = atan2(y, x)
        end
        clampedX, clampedY = x, y
    end
    for _, animal in ipairs(group.cells) do
        animal.x, animal.y = animal.x + clampedX, animal.y + clampedY
        animal.heading = heading
    end
end

local function upkeep(genes)
    local cost = params.cost
    return cost.base
        + cost.size * genes.size
        + cost.sight * genes.sight
        + cost.speed * genes.speed ^ 2 * genes.size / params.referenceSize
end

local function eat(world, groupOf, animal, target)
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
        colonies.feed(animal, meal)
        return
    end
    -- an earlier bite of this step may have changed the colony
    local bite = attack(groupOf, animal, target)
    if bite == "tear" then
        colonies.detach(target)
    elseif bite == "swallow" then
        target.eaten = true
        colonies.detach(target)
        colonies.feed(animal, meal * target.genes.size)
        animal.digesting = params.species.predator.digest
    end
end

function animals.step(world)
    local list = world.animals
    local cells = grid.new(world.width, world.height, params.gridCell)
    for i = 1, #list do cells:insert(list[i]) end
    local groups, groupOf = gather(list)

    -- everyone decides from the same positions, whatever the list order
    local headings, reaches, targets = {}, {}, {}
    local context = { world = world, groupOf = groupOf }
    for i = 1, #groups do
        headings[i], reaches[i] = decide(world, cells, context, groups[i], targets)
    end
    for i = 1, #groups do move(world, groups[i], headings[i], reaches[i]) end
    for i = 1, #list do
        local animal = list[i]
        if targets[animal] and not animal.eaten then eat(world, groupOf, animal, targets[animal]) end
    end

    local alive = {}
    for i = 1, #list do
        local animal = list[i]
        animal.energy = animal.energy - upkeep(animal.genes) * params.step
        animal.age = animal.age + params.step
        if animal.digesting then
            animal.digesting = animal.digesting > params.step and animal.digesting - params.step or nil
        end
        if not animal.eaten and animal.energy > 0 and animal.age < animal.lifespan then
            alive[#alive + 1] = animal
            -- a starving cell lets go, which is how an oversized colony falls apart
            if animal.energy < params.species[animal.species].starving then colonies.detach(animal) end
        else
            colonies.detach(animal)
        end
    end
    world.animals = alive
end

return animals
