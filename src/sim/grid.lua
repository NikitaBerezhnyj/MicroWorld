local floor, max, min = math.floor, math.max, math.min

local Grid = {}
Grid.__index = Grid

local function cellIndex(value, size, count)
    return max(0, min(count - 1, floor(value / size)))
end

function Grid:insert(item)
    local index = cellIndex(item.y, self.size, self.rows) * self.columns
        + cellIndex(item.x, self.size, self.columns)
    local cell = self.cells[index]
    if not cell then
        cell = {}
        self.cells[index] = cell
    end
    cell[#cell + 1] = item
end

-- visits items within the radius until visit returns true
function Grid:each(x, y, radius, visit)
    local size, columns = self.size, self.columns
    for row = cellIndex(y - radius, size, self.rows), cellIndex(y + radius, size, self.rows) do
        for column = cellIndex(x - radius, size, columns), cellIndex(x + radius, size, columns) do
            local cell = self.cells[row * columns + column]
            for i = 1, cell and #cell or 0 do
                local item = cell[i]
                local dx, dy = item.x - x, item.y - y
                if dx * dx + dy * dy <= radius * radius and visit(item) then
                    return true
                end
            end
        end
    end
    return false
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
