local floor, max, min = math.floor, math.max, math.min

local Grid = {}
Grid.__index = Grid

local function cellIndex(value, size, count)
    return max(0, min(count - 1, floor(value / size)))
end

local function indexOf(cells, item)
    return cellIndex(item.y, cells.size, cells.rows) * cells.columns
        + cellIndex(item.x, cells.size, cells.columns)
end

-- the item must not have moved since it was inserted
function Grid:remove(item)
    local cell = self.cells[indexOf(self, item)]
    for i = 1, cell and #cell or 0 do
        if cell[i] == item then
            table.remove(cell, i)
            return
        end
    end
end

function Grid:insert(item)
    local index = indexOf(self, item)
    local cell = self.cells[index]
    if not cell then
        cell = {}
        self.cells[index] = cell
    end
    cell[#cell + 1] = item
end

-- visits items within the radius until visit returns true
-- takes a context like nearest does
function Grid:each(x, y, radius, visit, context)
    local size, columns = self.size, self.columns
    for row = cellIndex(y - radius, size, self.rows), cellIndex(y + radius, size, self.rows) do
        for column = cellIndex(x - radius, size, columns), cellIndex(x + radius, size, columns) do
            local cell = self.cells[row * columns + column]
            for i = 1, cell and #cell or 0 do
                local item = cell[i]
                local dx, dy = item.x - x, item.y - y
                if dx * dx + dy * dy <= radius * radius and visit(item, context) then
                    return true
                end
            end
        end
    end
    return false
end

-- the closest accepted item within the radius and its squared distance
-- takes a context so that callers need no closure: LuaJIT does not compile their creation
function Grid:nearest(x, y, radius, accept, context)
    local size, columns, cells = self.size, self.columns, self.cells
    local best, bestDistance = nil, math.huge
    local limit = radius * radius
    for row = cellIndex(y - radius, size, self.rows), cellIndex(y + radius, size, self.rows) do
        for column = cellIndex(x - radius, size, columns), cellIndex(x + radius, size, columns) do
            local cell = cells[row * columns + column]
            if cell then
                for i = 1, #cell do
                    local item = cell[i]
                    local dx, dy = item.x - x, item.y - y
                    local distance = dx * dx + dy * dy
                    if distance <= limit and distance < bestDistance and (not accept or accept(item, context)) then
                        best, bestDistance = item, distance
                    end
                end
            end
        end
    end
    return best, bestDistance
end

return {
    new = function(width, height, size)
        return setmetatable({
            size = size,
            columns = math.ceil(width / size),
            rows = math.ceil(height / size),
            cells = {},
        }, Grid)
    end,
}
