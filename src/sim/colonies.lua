local grid = require("sim.grid")
local params = require("sim.params")
local rng = require("sim.rng")
local walls = require("sim.walls")

local sqrt, max, min = math.sqrt, math.max, math.min

local colonies = {}

-- bonds always form a tree, so a cell with one bond can leave without splitting the rest
function colonies.members(animal)
    local result = { animal }
    if #animal.bonds == 0 then return result end
    local seen = { [animal] = true }
    local i = 1
    while result[i] do
        for _, other in ipairs(result[i].bonds) do
            if not seen[other] then
                seen[other] = true
                result[#result + 1] = other
            end
        end
        i = i + 1
    end
    return result
end

function colonies.bond(first, second)
    for _, member in ipairs(colonies.members(first)) do
        if member == second then return end
    end
    first.bonds[#first.bonds + 1] = second
    second.bonds[#second.bonds + 1] = first
end

function colonies.detach(animal)
    for _, other in ipairs(animal.bonds) do
        for i = #other.bonds, 1, -1 do
            if other.bonds[i] == animal then table.remove(other.bonds, i) end
        end
    end
    animal.bonds = {}
end

-- what a predator of this strength can do to one cell of a herbivore colony of this many cells
function colonies.bite(strength, prey, count)
    if prey.species ~= "herbivore" then return nil end
    local size = prey.genes.size
    if count < params.colony.shield then
        return size < strength and "swallow" or nil
    end
    return #prey.bonds == 1 and strength > params.colony.tear * size and "tear" or nil
end

-- only the hungry take a share, so the last of them gets a whole meal and can divide
function colonies.feed(animal, amount)
    local full = params.species[animal.species].full
    local hungry = {}
    for _, member in ipairs(colonies.members(animal)) do
        if member.energy < full then hungry[#hungry + 1] = member end
    end
    if #hungry == 0 then hungry[1] = animal end
    for _, member in ipairs(hungry) do
        member.energy = member.energy + amount / #hungry
    end
end

-- puts a newborn against the outer side of its parent
function colonies.keep(world, parent, child)
    local x, y = 0, 0
    local cells = colonies.members(parent)
    for _, cell in ipairs(cells) do
        x, y = x + cell.x, y + cell.y
    end
    local dx, dy = parent.x - x / #cells, parent.y - y / #cells
    local length = sqrt(dx * dx + dy * dy)
    if length < 1e-6 then
        dx, dy, length = math.cos(child.heading), math.sin(child.heading), 1
    end
    local reach = (parent.genes.size + child.genes.size) / length
    x = max(0, min(world.width, parent.x + dx * reach))
    y = max(0, min(world.height, parent.y + dy * reach))
    if walls.overlap(world, x, y, child.genes.size) > 0 then return end
    child.x, child.y = x, y
    colonies.bond(parent, child)
end

local function canStick(animal)
    return animal.energy >= params.species[animal.species].starving
end

local function cling(other, context)
    local animal, world = context.animal, context.world
    local reach = animal.genes.size + other.genes.size
    if other.species == animal.species
        and (other.x - animal.x) ^ 2 + (other.y - animal.y) ^ 2 <= reach * reach
        and rng.float(world.rng) < params.colony.stickChance
            * animal.genes.stickiness * other.genes.stickiness * params.step then
        colonies.bond(animal, other)
    end
end

-- touching cells of one species sometimes cling to each other
function colonies.stick(world)
    local cells = grid.new(world.width, world.height, params.gridCell)
    local context = { world = world }
    for i = 1, #world.animals do
        local animal = world.animals[i]
        if canStick(animal) then
            context.animal = animal
            -- only earlier animals are in the grid, so each pair meets once
            cells:each(animal.x, animal.y, animal.genes.size + params.genes.size.max, cling, context)
            cells:insert(animal)
        end
    end
end

return colonies
