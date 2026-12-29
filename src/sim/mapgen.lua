local params = require("sim.params")
local rng = require("sim.rng")
local walls = require("sim.walls")

local floor, ceil, max = math.floor, math.ceil, math.max

local mapgen = {}

local function between(generator, low, high)
    return low + floor(rng.float(generator) * (high - low + 1))
end

function mapgen.empty()
end

function mapgen.random(world)
    local settings = params.wall
    local columns, rows = walls.cellAt(world, world.width - 1, world.height - 1)
    columns, rows = columns + 1, rows + 1
    local target = columns * rows * settings.randomShare
    while world.wallCount < target do
        local column, row = between(world.rng, 0, columns - 1), between(world.rng, 0, rows - 1)
        local across = rng.float(world.rng) < 0.5
        for i = 0, between(world.rng, settings.strip.min, settings.strip.max) - 1 do
            walls.set(world, column + (across and i or 0), row + (across and 0 or i), true)
        end
    end
end

-- cells taken by the walls between chambers, with the world edges as the outermost two
local function lines(cells)
    local count = max(2, floor(cells * params.wall.cell / params.wall.chamber + 0.5))
    local result = { -1 }
    for i = 1, count - 1 do result[#result + 1] = floor(i * cells / count) end
    result[#result + 1] = cells
    return result
end

-- every stretch of wall between two chambers gets a door, so all of them are connected
local function divide(world, linesAcross, linesAlong, set)
    for i = 2, #linesAcross - 1 do
        for j = 1, #linesAlong - 1 do
            local first, last = linesAlong[j] + 1, linesAlong[j + 1] - 1
            -- not at an end: beside the world edge a big body could pass half outside
            local door = between(world.rng, first + 1, last - 1)
            for k = first, last do
                if k ~= door then set(linesAcross[i], k) end
            end
        end
    end
end

function mapgen.rooms(world)
    local columns = lines(ceil(world.width / params.wall.cell))
    local rows = lines(ceil(world.height / params.wall.cell))
    divide(world, columns, rows, function(column, row) walls.set(world, column, row, true) end)
    divide(world, rows, columns, function(row, column) walls.set(world, column, row, true) end)
    for i = 2, #columns - 1 do
        for j = 2, #rows - 1 do walls.set(world, columns[i], rows[j], true) end
    end
end

return mapgen
