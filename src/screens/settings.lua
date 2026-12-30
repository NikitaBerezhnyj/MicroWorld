local dialog = require("screens.dialog")
local stack = require("screens.stack")
local widgets = require("ui.widgets")

local settings = {}

function settings.new()
    local fullscreen = widgets.toggle({
        dx = 40, dy = 76, w = 280, h = 40, key = "settings.fullscreen",
        onChange = function(value) love.window.setFullscreen(value, "desktop") end,
    })
    local back = widgets.button({ dx = 40, dy = 144, w = 280, h = 52, key = "back", onClick = stack.pop })
    return dialog.new({
        key = "settings.title", w = 360, h = 224,
        children = { fullscreen, back },
        widgets = { fullscreen = fullscreen, back = back },
        -- the system can leave full screen without the toggle
        refresh = function() fullscreen.value = love.window.getFullscreen() end,
    })
end

return settings
