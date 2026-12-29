local stack = require("screens.stack")
local widgets = require("ui.widgets")

local WIDTH, HEIGHT = 360, 160

local Pause = {}
Pause.__index = Pause

-- follows the window, which may be resized while paused
function Pause:layout()
    local width, height = love.graphics.getDimensions()
    local panel, button = self.panel, self.button
    panel.x, panel.y = math.floor((width - WIDTH) / 2), math.floor((height - HEIGHT) / 2)
    button.x, button.y = panel.x + 40, panel.y + 80
end

function Pause:draw()
    self:layout()
    love.graphics.setColor(0, 0, 0, 0.35)
    love.graphics.rectangle("fill", 0, 0, love.graphics.getDimensions())
    self.panel:draw()
end

for _, event in ipairs({ "mousemoved", "mousepressed", "mousereleased" }) do
    Pause[event] = function(self, ...)
        self.panel[event](self.panel, ...)
    end
end

function Pause:keypressed(key)
    if key == "escape" then stack.pop() end
end

local pause = {}

function pause.new()
    local button = widgets.button({ w = WIDTH - 80, h = 52, key = "pause.resume", onClick = stack.pop })
    local panel = widgets.panel({ w = WIDTH, h = HEIGHT, key = "pause.title", children = { button } })
    local screen = setmetatable({ panel = panel, button = button }, Pause)
    screen:layout()
    return screen
end

return pause
