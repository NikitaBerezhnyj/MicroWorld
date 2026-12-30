local params = require("sim.params")

local floor, ceil, sqrt, max, min = math.floor, math.ceil, math.sqrt, math.max, math.min

local walls = {}

-- how deep a body may sit in a wall through rounding alone
local SLACK = 1e-6

local function columns(world)
    return ceil(world.width / params.wall.cell)
end

function walls.cellAt(world, x, y)
    local size = params.wall.cell
    return floor(x / size), floor(y / size)
end

function walls.has(world, column, row)
    -- a column outside the world would read a cell of the neighbouring row
    return column >= 0 and column < columns(world)
        and world.walls[row * columns(world) + column] == true
end

function walls.set(world, column, row, present)
    if column < 0 or row < 0 or column >= columns(world) or row >= ceil(world.height / params.wall.cell)
        or walls.has(world, column, row) == present then
        return
    end
    world.walls[row * columns(world) + column] = present or nil
    world.wallCount = world.wallCount + (present and 1 or -1)
end

-- how deep a circle sits in the deepest wall cell it touches, and the push that takes it out
function walls.overlap(world, x, y, radius)
    local deepest, pushX, pushY = 0, 0, 0
    if world.wallCount == 0 then return deepest, pushX, pushY end
    local size = params.wall.cell
    local firstColumn, firstRow = walls.cellAt(world, max(0, x - radius), max(0, y - radius))
    local lastColumn, lastRow = walls.cellAt(world, min(world.width, x + radius), min(world.height, y + radius))
    for row = firstRow, lastRow do
        for column = firstColumn, lastColumn do
            if walls.has(world, column, row) then
                local dx = x - max(column * size, min((column + 1) * size, x))
                local dy = y - max(row * size, min((row + 1) * size, y))
                local distance = sqrt(dx * dx + dy * dy)
                local depth = radius - distance
                if depth > deepest and depth > SLACK then
                    deepest, pushX, pushY = depth, 0, 0
                    -- a centre inside a wall has no way out to point at
                    if distance > 0 then
                        pushX, pushY = dx / distance * depth, dy / distance * depth
                    end
                end
            end
        end
    end
    return deepest, pushX, pushY
end

-- whether a body can go in a straight line until it is within `reach` of the target
function walls.reaches(world, x, y, targetX, targetY, radius, reach)
    if world.wallCount == 0 then return true end
    local dx, dy = targetX - x, targetY - y
    local distance = sqrt(dx * dx + dy * dy)
    local length = distance - reach
    if length <= 0 then return true end
    -- samples one radius apart leave no room for a wall cell between them
    local steps = ceil(length / radius)
    for i = 1, steps do
        local travelled = length * i / steps / distance
        if walls.overlap(world, x + dx * travelled, y + dy * travelled, radius) > 0 then
            return false
        end
    end
    return true
end

-- moves a rigid group of cells by up to (dx, dy), sliding along walls; returns the offset it can take
function walls.slide(world, cells, dx, dy, lowX, highX, lowY, highY)
    -- steps shorter than the smallest body cannot jump into a wall
    local steps = ceil(sqrt(dx * dx + dy * dy) / (params.genes.size.min / 2))
    local x, y = 0, 0
    for _ = 1, steps do
        local nextX, nextY = x + dx / steps, y + dy / steps
        local free = false
        for _ = 1, 4 do
            nextX = max(lowX, min(highX, nextX))
            nextY = max(lowY, min(highY, nextY))
            local deepest, pushX, pushY = 0, 0, 0
            for _, cell in ipairs(cells) do
                local depth, awayX, awayY = walls.overlap(world, cell.x + nextX, cell.y + nextY, cell.genes.size)
                if depth > deepest then deepest, pushX, pushY = depth, awayX, awayY end
            end
            if deepest == 0 then
                free = true
                break
            end
            nextX, nextY = nextX + pushX, nextY + pushY
        end
        if not free then break end
        x, y = nextX, nextY
    end
    return x, y
end

return walls
