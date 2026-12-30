local i18n = require("i18n")
local theme = require("ui.theme")

local colors = theme.colors
local KNOB = 11
local SWITCH_W, SWITCH_H = 52, 28

local function inside(self, x, y)
    return x >= self.x and x < self.x + self.w and y >= self.y and y < self.y + self.h
end

local function write(text, weight, size, color, x, y, width, align)
    local font = theme.font(weight, size)
    love.graphics.setFont(font)
    love.graphics.setColor(color)
    love.graphics.printf(text, x, math.floor(y - font:getHeight() / 2), width, align)
end

-- every surface is built like the creatures: a membrane around a body
local function cell(x, y, w, h, radius, fill, rim, width)
    love.graphics.setColor(rim)
    love.graphics.rectangle("fill", x, y, w, h, radius)
    love.graphics.setColor(fill)
    love.graphics.rectangle("fill", x + width, y + width, w - 2 * width, h - 2 * width, radius - width)
end

local Button = {}
Button.__index = Button

function Button:mousemoved(x, y)
    self.hovered = inside(self, x, y)
end

function Button:mousepressed(x, y, button)
    if button == 1 and inside(self, x, y) then self.pressed = true end
end

function Button:mousereleased(x, y, button)
    if button ~= 1 or not self.pressed then return end
    self.pressed = false
    if inside(self, x, y) then self:activate() end
end

function Button:activate()
    if self.onClick then self.onClick() end
end

function Button:draw()
    local kind = "button"
    if self.selected then kind = "selected" elseif self.primary then kind = "primary" end
    local style = colors[kind]
    local sink = self.pressed and 2 or 0
    local radius = math.min(self.h / 2, 20)
    cell(self.x, self.y + sink, self.w, self.h - sink, radius,
        self.hovered and style.hover or style.fill, style.rim, self.selected and 4 or 3)
    local x, middle = self.x + self.w / 2, self.y + (self.h + sink) / 2
    if self.icon then
        self.icon(x, self.key and middle - 8 or middle, style.ink)
        if self.key then
            write(i18n.t(self.key), "bold", 13, style.ink, self.x, middle + 16, self.w, "center")
        end
    else
        write(self.text or i18n.t(self.key), "bold", 18, style.ink, self.x, middle, self.w, "center")
    end
    if self.hint then
        write(self.hint, "bold", 12, style.ink, self.x, self.y + 12 + sink, self.w - 10, "right")
    end
end

local Toggle = setmetatable({}, Button)
Toggle.__index = Toggle

function Toggle:activate()
    self.value = not self.value
    if self.onChange then self.onChange(self.value) end
end

function Toggle:draw()
    local middle = self.y + self.h / 2
    local left, top = self.x + self.w - SWITCH_W, middle - SWITCH_H / 2
    write(i18n.t(self.key), "regular", 18, colors.text, self.x, middle, self.w - SWITCH_W, "left")
    love.graphics.setColor(self.value and colors.accent or colors.track)
    love.graphics.rectangle("fill", left, top, SWITCH_W, SWITCH_H, SWITCH_H / 2)
    if self.hovered then
        love.graphics.setColor(colors.text)
        love.graphics.setLineWidth(2)
        love.graphics.rectangle("line", left, top, SWITCH_W, SWITCH_H, SWITCH_H / 2)
    end
    love.graphics.setColor(colors.panel)
    local knobX = self.value and left + SWITCH_W - SWITCH_H / 2 or left + SWITCH_H / 2
    love.graphics.circle("fill", knobX, middle, SWITCH_H / 2 - (self.pressed and 6 or 4))
end

local Slider = {}
Slider.__index = Slider

function Slider:drag(x)
    local share = (x - self.x - KNOB) / (self.w - 2 * KNOB)
    local value = self.min + math.max(0, math.min(1, share)) * (self.max - self.min)
    if self.step then value = math.floor(value / self.step + 0.5) * self.step end
    if value == self.value then return end
    self.value = value
    if self.onChange then self.onChange(value) end
end

function Slider:mousemoved(x, y)
    self.hovered = inside(self, x, y)
    if self.pressed then self:drag(x) end
end

function Slider:mousepressed(x, y, button)
    if button == 1 and inside(self, x, y) then
        self.pressed = true
        self:drag(x)
    end
end

function Slider:mousereleased(_, _, button)
    if button == 1 then self.pressed = false end
end

function Slider:draw()
    local trackY = self.y + self.h - KNOB
    local share = (self.value - self.min) / (self.max - self.min)
    local knobX = self.x + KNOB + share * (self.w - 2 * KNOB)
    write(i18n.t(self.key), "regular", 18, colors.text, self.x, self.y + 10, self.w, "left")
    if self.step then
        write(tostring(self.value), "bold", 18, colors.text, self.x, self.y + 10, self.w, "right")
    end
    love.graphics.setColor(colors.track)
    love.graphics.rectangle("fill", self.x, trackY - 4, self.w, 8, 4)
    love.graphics.setColor(colors.accent)
    love.graphics.rectangle("fill", self.x, trackY - 4, knobX - self.x, 8, 4)
    local knob = self.pressed and KNOB + 1 or KNOB
    love.graphics.setColor(colors.text)
    love.graphics.circle("fill", knobX, trackY, knob)
    love.graphics.setColor((self.hovered or self.pressed) and colors.panel or colors.accent)
    love.graphics.circle("fill", knobX, trackY, knob - 3)
end

local Label = {}
Label.__index = Label

function Label:draw()
    write(self.text or i18n.t(self.key), "regular", 18, colors.text, self.x, self.y + self.h / 2, self.w, "left")
end

-- a field for a whole number; a click selects it, so that typing replaces it
local Field = {}
Field.__index = Field

function Field:mousemoved(x, y)
    self.hovered = inside(self, x, y)
end

function Field:mousepressed(x, y, button)
    if button == 1 then self.selected = inside(self, x, y) end
end

function Field:textinput(text)
    if not text:match("^%d+$") then return end
    if self.selected then self.value, self.selected = "", false end
    self.value = (self.value .. text):sub(1, self.digits)
end

function Field:keypressed(key)
    if key ~= "backspace" then return end
    self.value = self.selected and "" or self.value:sub(1, -2)
    self.selected = false
end

function Field:draw()
    love.graphics.setColor(colors.track)
    love.graphics.rectangle("fill", self.x, self.y, self.w, self.h, theme.radius)
    if self.hovered then
        love.graphics.setColor(colors.text)
        love.graphics.setLineWidth(2)
        love.graphics.rectangle("line", self.x, self.y, self.w, self.h, theme.radius)
    end
    local font = theme.font("bold", 18)
    local width, middle = font:getWidth(self.value), self.y + self.h / 2
    local left, top = self.x + 16, math.floor(middle - font:getHeight() / 2)
    if self.selected then
        love.graphics.setColor(colors.panel)
        love.graphics.rectangle("fill", left - 3, top, width + 6, font:getHeight(), 4)
    else
        love.graphics.setColor(colors.accent)
        love.graphics.rectangle("fill", left + width + 2, top + 2, 2, font:getHeight() - 4)
    end
    write(self.value, "bold", 18, colors.text, left, middle, self.w - 16, "left")
end

local Panel = {}
Panel.__index = Panel

-- an event reaches the children that handle it
for _, event in ipairs({ "mousemoved", "mousepressed", "mousereleased", "keypressed", "textinput" }) do
    Panel[event] = function(self, ...)
        for _, child in ipairs(self.children) do
            if child[event] then child[event](child, ...) end
        end
    end
end

function Panel:draw()
    cell(self.x - 6, self.y - 6, self.w + 12, self.h + 12, 32, colors.panel, colors.membrane, 6)
    if self.key then
        local size = self.key == "app.title" and 40 or 26
        write(i18n.t(self.key), "bold", size, colors.text, self.x, self.y + 38, self.w, "center")
    end
    for _, child in ipairs(self.children) do child:draw() end
end

local widgets = {}

-- one line or wrapped block of text, centred vertically on y
widgets.write = write
widgets.cell = cell

-- every widget takes x, y, w, h; button, toggle, slider and label also take an i18n key
-- a button may also take icon(x, y), a key hint and a selected flag; with an icon the key is optional
-- a button or a label may take a ready text instead of the key
-- a slider with a step shows its value; a field takes a string value and the most digits it holds
function widgets.button(options)
    return setmetatable(options, Button)
end

function widgets.toggle(options)
    return setmetatable(options, Toggle)
end

function widgets.slider(options)
    return setmetatable(options, Slider)
end

function widgets.label(options)
    return setmetatable(options, Label)
end

function widgets.field(options)
    return setmetatable(options, Field)
end

function widgets.panel(options)
    return setmetatable(options, Panel)
end

return widgets
