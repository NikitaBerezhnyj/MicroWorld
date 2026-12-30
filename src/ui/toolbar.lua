local theme = require("ui.theme")
local widgets = require("ui.widgets")

local colors = theme.colors

local HEIGHT, MARGIN, PADDING, GAP, GROUP = 80, 10, 12, 6, 20
local BUTTON_H, TOOL_W, SPEED_W, SLIDER_W = 56, 80, 44, 180

local function blocks(x, y, mode)
    for _, dx in ipairs({ -12, 1 }) do
        for _, dy in ipairs({ -11, 1 }) do
            love.graphics.rectangle(mode, x + dx, y + dy, 11, 10, 3)
        end
    end
end

-- on the selected button a species colour would sink into the fill
local function tint(color, ink)
    return ink == colors.selected.ink and ink or color
end

local function creature(x, y, color, radius)
    love.graphics.setColor(color)
    love.graphics.circle("fill", x + 3, y, radius)
    love.graphics.setLineWidth(2)
    love.graphics.line(x + 3 - radius, y, x - radius - 2, y - 3, x - radius - 6, y + 2)
end

local ICONS = {
    wall = function(x, y, ink)
        love.graphics.setColor(ink)
        blocks(x, y, "fill")
    end,
    erase_wall = function(x, y, ink)
        love.graphics.setColor(ink)
        love.graphics.setLineWidth(1.5)
        blocks(x, y, "line")
        love.graphics.setColor(colors.predator)
        love.graphics.setLineWidth(3)
        love.graphics.line(x - 13, y + 12, x + 13, y - 12)
    end,
    food = function(x, y, ink)
        love.graphics.setColor(tint(colors.food, ink))
        love.graphics.circle("fill", x - 7, y + 4, 5)
        love.graphics.circle("fill", x + 8, y + 3, 5)
        love.graphics.circle("fill", x, y - 6, 5)
    end,
    herbivore = function(x, y, ink) creature(x, y, tint(colors.herbivore, ink), 8) end,
    predator = function(x, y, ink) creature(x, y, tint(colors.predator, ink), 11) end,
    remove = function(x, y, ink)
        love.graphics.setColor(ink)
        love.graphics.setLineWidth(4)
        love.graphics.line(x - 8, y - 8, x + 8, y + 8)
        love.graphics.line(x - 8, y + 8, x + 8, y - 8)
    end,
}

local function pauseIcon(x, y, ink)
    love.graphics.setColor(ink)
    love.graphics.rectangle("fill", x - 8, y - 10, 6, 20, 2)
    love.graphics.rectangle("fill", x + 2, y - 10, 6, 20, 2)
end

local Toolbar = {}
Toolbar.__index = Toolbar

-- centred along the bottom edge of the window, which may be resized at any time
function Toolbar:layout()
    local width, height = love.graphics.getDimensions()
    local panel = self.panel
    panel.x, panel.y = math.floor((width - panel.w) / 2), height - HEIGHT - MARGIN
    for _, child in ipairs(panel.children) do
        child.x, child.y = panel.x + child.offset, panel.y + PADDING
    end
end

function Toolbar:contains(x, y)
    self:layout()
    local panel = self.panel
    return x >= panel.x and x < panel.x + panel.w and y >= panel.y and y < panel.y + panel.h
end

function Toolbar:draw()
    self:layout()
    local game = self.game
    for name, button in pairs(self.tools) do button.selected = game.tool == name end
    for speed, button in pairs(self.speeds) do button.selected = not game.paused and game.speed == speed end
    self.pause.selected = game.paused
    self.panel:draw()
end

for _, event in ipairs({ "mousemoved", "mousepressed", "mousereleased" }) do
    Toolbar[event] = function(self, ...)
        self:layout()
        self.panel[event](self.panel, ...)
    end
end

-- forgets a press whose release will never arrive
function Toolbar:release()
    for _, child in ipairs(self.panel.children) do child.pressed, child.hovered = false, false end
end

local toolbar = {}

toolbar.height = HEIGHT + MARGIN
toolbar.tools = { "wall", "erase_wall", "food", "herbivore", "predator", "remove" }
toolbar.speeds = { { value = 1, hotkey = "z" }, { value = 4, hotkey = "x" }, { value = 16, hotkey = "c" } }

-- game gives tool, speed, paused, foodGrowth and takes selectTool, setSpeed, togglePause, setFoodGrowth
function toolbar.new(game)
    local result = setmetatable({ game = game, tools = {}, speeds = {} }, Toolbar)
    local children, offset = {}, PADDING
    local function place(child, width)
        child.offset, child.w = offset, width
        child.x, child.y, child.h = 0, 0, BUTTON_H
        children[#children + 1] = child
        offset = offset + width + GAP
        return child
    end

    for i, name in ipairs(toolbar.tools) do
        result.tools[name] = place(widgets.button({
            key = "tool." .. name, icon = ICONS[name], hint = tostring(i),
            onClick = function() game:selectTool(name) end,
        }), TOOL_W)
    end
    offset = offset + GROUP - GAP
    result.pause = place(widgets.button({ icon = pauseIcon, onClick = function() game:togglePause() end }), SPEED_W)
    for _, speed in ipairs(toolbar.speeds) do
        result.speeds[speed.value] = place(widgets.button({
            key = "speed." .. speed.value, hint = speed.hotkey:upper(),
            onClick = function() game:setSpeed(speed.value) end,
        }), SPEED_W)
    end
    offset = offset + GROUP - GAP
    result.slider = place(widgets.slider({
        key = "tools.food_growth", min = 0, max = 3, value = game.foodGrowth,
        onChange = function(value) game:setFoodGrowth(value) end,
    }), SLIDER_W)

    result.panel = widgets.panel({ x = 0, y = 0, w = offset - GAP + PADDING, h = HEIGHT, children = children })
    result:layout()
    return result
end

return toolbar
