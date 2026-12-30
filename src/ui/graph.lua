local history = require("sim.history")
local i18n = require("i18n")
local theme = require("ui.theme")
local widgets = require("ui.widgets")

local floor, max = math.floor, math.max
local colors = theme.colors

-- short enough to leave the middle of the world free
local WIDTH, HEIGHT, MARGIN, PADDING = 260, 134, 10, 10
local LABEL, FOOD_PLOT, ANIMAL_PLOT = 16, 34, 42
-- the folded panel, and the corner of the open one that folds it
local FOLDED_W, FOLDED_H, FOLD = 92, 34, 28

local Graph = {}
Graph.__index = Graph

-- in the top right corner of the window, unless a panel places it by dx and dy
function Graph:layout()
    if self.dx then return end
    self.w, self.h = self.folded and FOLDED_W or WIDTH, self.folded and FOLDED_H or HEIGHT
    self.x, self.y = love.graphics.getWidth() - self.w - MARGIN, MARGIN
end

function Graph:toggle()
    self.folded = not self.folded
    self:layout()
end

-- the folded panel opens wherever it is clicked, the open one only by its corner
function Graph:mousepressed(x, y, button)
    self:layout()
    if button ~= 1 or self.dx or not self:contains(x, y) then return end
    if self.folded or (x >= self.x + self.w - FOLD and y < self.y + FOLD) then self:toggle() end
end

local function chevron(x, y, up)
    local tip = up and -3 or 3
    love.graphics.setColor(colors.text)
    love.graphics.setLineWidth(2)
    love.graphics.line(x - 5, y - tip, x, y + tip, x + 5, y - tip)
end

function Graph:contains(x, y)
    self:layout()
    return x >= self.x and x < self.x + self.w and y >= self.y and y < self.y + self.h
end

local function label(text, x, y, width, align)
    widgets.write(text, "bold", 13, colors.text, x, y + LABEL / 2, width, align)
end

local function legend(key, color, count, x, y)
    love.graphics.setColor(color)
    love.graphics.circle("fill", x + 4, y + LABEL / 2, 4)
    label(i18n.t(key, count), x + 12, y, WIDTH, "left")
end

-- one plot of the named series on a shared scale, from the birth of the world to now
local function plot(shown, names, x, y, width, height)
    love.graphics.setColor(colors.plot)
    love.graphics.rectangle("fill", x, y, width, height, 8)
    local now, record = shown.now, shown
    local top = 1
    for _, name in ipairs(names) do
        top = max(top, now[name])
        for _, sample in ipairs(record.samples) do top = max(top, sample[name]) end
    end
    local span = max(shown.steps, 1)
    local left, bottom = x + 3, y + height - 3
    local across, up = width - 6, height - 6
    love.graphics.setLineWidth(2)
    love.graphics.setLineJoin("none")
    for _, name in ipairs(names) do
        local points = {}
        for i, sample in ipairs(record.samples) do
            points[#points + 1] = left + across * (i - 1) * record.interval / span
            points[#points + 1] = bottom - up * sample[name] / top
        end
        points[#points + 1] = left + across
        points[#points + 1] = bottom - up * now[name] / top
        love.graphics.setColor(colors[name])
        love.graphics.line(points)
    end
    love.graphics.setLineJoin("miter")
end

-- what the panel tells: the world as it is, or as it was when its last animal died
function Graph:shown()
    local state = self.state
    local record, ended = state.history, state.extinctAt
    local now = history.count(state)
    if not ended then
        return { steps = state.steps, now = now, samples = record.samples, interval = record.interval }
    end
    local samples = {}
    for i, sample in ipairs(record.samples) do
        if (i - 1) * record.interval > ended then break end
        samples[i] = sample
    end
    local last = samples[#samples] or now
    return {
        steps = ended, samples = samples, interval = record.interval,
        now = { food = last.food, herbivore = 0, predator = 0 },
    }
end

function Graph:draw()
    self:layout()
    local shown = self:shown()
    local now = shown.now
    local seconds = floor(shown.steps * self.step)
    local time = i18n.t("graph.time", floor(seconds / 60), seconds % 60)
    -- inside a dialog the dialog is the cell already
    if not self.dx then widgets.cell(self.x, self.y, self.w, self.h, self.folded and 17 or 20, colors.panel, colors.membrane, 4) end
    if self.folded then
        label(time, self.x + PADDING + 4, self.y + (self.h - LABEL) / 2, self.w, "left")
        return chevron(self.x + self.w - 18, self.y + self.h / 2, false)
    end
    local x, y, width = self.x + PADDING, self.y + 8, self.w - 2 * PADDING
    local corner = self.dx and 0 or FOLD - PADDING
    legend("graph.food", colors.food, now.food, x, y)
    label(time, x, y, width - corner, "right")
    if not self.dx then chevron(self.x + self.w - 17, y + LABEL / 2, true) end
    y = y + LABEL
    plot(shown, { "food" }, x, y, width, FOOD_PLOT)
    y = y + FOOD_PLOT + 4
    legend("graph.herbivores", colors.herbivore, now.herbivore, x, y)
    legend("graph.predators", colors.predator, now.predator, x + 124, y)
    plot(shown, { "herbivore", "predator" }, x, y + LABEL, width, ANIMAL_PLOT)
end

local graph = {}

-- step is the length of one simulation step in seconds; place may give dx, dy and another width
function graph.new(state, step, place)
    local result = { state = state, step = step, x = 0, y = 0, w = WIDTH, h = HEIGHT }
    for key, value in pairs(place or {}) do result[key] = value end
    return setmetatable(result, Graph)
end

return graph
