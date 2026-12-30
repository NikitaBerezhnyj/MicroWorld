local stack = require("screens.stack")
local theme = require("ui.theme")
local widgets = require("ui.widgets")

local floor = math.floor

local Dialog = {}
Dialog.__index = Dialog

-- follows the window, which may be resized at any time
function Dialog:layout()
    local width, height = love.graphics.getDimensions()
    local panel = self.panel
    panel.x, panel.y = floor((width - panel.w) / 2), floor((height - panel.h) / 2)
    for _, child in ipairs(panel.children) do
        child.x, child.y = panel.x + child.dx, panel.y + child.dy
    end
    if self.refresh then self.refresh() end
end

function Dialog:draw(isTop)
    if not isTop then return end
    self:layout()
    love.graphics.setColor(theme.colors.veil)
    love.graphics.rectangle("fill", 0, 0, love.graphics.getDimensions())
    self.panel:draw()
end

for _, event in ipairs({ "mousemoved", "mousepressed", "mousereleased", "textinput" }) do
    Dialog[event] = function(self, ...)
        self:layout()
        self.panel[event](self.panel, ...)
    end
end

function Dialog:keypressed(key)
    if key == "escape" then
        if not self.root then stack.pop() end
    else
        self.panel:keypressed(key)
    end
end

local dialog = {}

-- a centred panel over whatever lies under it; Esc closes it unless it is the root one
-- options: key, w, h, children placed by dx and dy from the corner of the panel,
-- widgets to reach by name, root, refresh() called on every layout
function dialog.new(options)
    local panel = widgets.panel({
        x = 0, y = 0, w = options.w, h = options.h, key = options.key, children = options.children,
    })
    local screen = setmetatable({
        panel = panel, widgets = options.widgets, root = options.root, refresh = options.refresh,
    }, Dialog)
    screen:layout()
    return screen
end

-- a dialog that is a column of wide buttons; entries are { name, i18n key, action }
function dialog.column(key, entries, root)
    local children, named = {}, {}
    for i, entry in ipairs(entries) do
        local button = widgets.button({
            dx = 40, dy = 80 + (i - 1) * 64, w = 280, h = 52, key = entry[2], onClick = entry[3], primary = i == 1 and #entries > 2,
        })
        children[i], named[entry[1]] = button, button
    end
    return dialog.new({
        key = key, w = 360, h = 80 + #entries * 64 + 16, children = children, widgets = named, root = root,
    })
end

return dialog
