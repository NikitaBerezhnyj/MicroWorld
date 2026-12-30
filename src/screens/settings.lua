local config = require("config")
local dialog = require("screens.dialog")
local i18n = require("i18n")
local stack = require("screens.stack")
local widgets = require("ui.widgets")

local floor = math.floor

local settings = {}

function settings.new()
    local fullscreen = widgets.toggle({
        dx = 40, dy = 76, w = 280, h = 40, key = "settings.fullscreen",
        onChange = function(value)
            love.window.setFullscreen(value, "desktop")
            config.write()
        end,
    })
    local back = widgets.button({ dx = 40, dy = 248, w = 280, h = 52, key = "back", onClick = stack.pop })
    local children, named = { fullscreen, back }, { fullscreen = fullscreen, back = back }

    for i, code in ipairs(i18n.languages) do
        local button = widgets.button({
            dx = 40 + (i - 1) % 2 * 144, dy = 128 + floor((i - 1) / 2) * 52, w = 136, h = 44,
            text = i18n.name(code),
            onClick = function()
                i18n.set(code)
                config.write()
            end,
        })
        children[#children + 1], named[code] = button, button
    end

    return dialog.new({
        key = "settings.title", w = 360, h = 328,
        children = children,
        widgets = named,
        refresh = function()
            -- the system can leave full screen without the toggle
            fullscreen.value = love.window.getFullscreen()
            for _, code in ipairs(i18n.languages) do named[code].selected = code == i18n.current end
        end,
    })
end

return settings
