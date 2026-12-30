local smokeName, smoking
for i, value in ipairs(arg) do
    if value == "--smoke" then
        smoking, smokeName = true, arg[i + 1]
    end
end

-- installed before any other require, so that load errors cannot open the blue screen
if smoking then require("smoke").installErrorHandler() end

local stack = require("screens.stack")
local theme = require("ui.theme")

local events = { "update", "draw", "mousemoved", "mousepressed", "mousereleased", "wheelmoved", "keypressed", "textinput" }
for _, event in ipairs(events) do
    love[event] = function(...) stack[event](...) end
end

function love.load()
    love.graphics.setBackgroundColor(theme.colors.background)
    local config = require("config")
    if smoking then
        -- the scenarios must neither depend on the player's settings nor overwrite them
        config.file = "settings-smoke.txt"
        love.filesystem.remove(config.file)
        return require("smoke").start(smokeName)
    end
    config.apply()
    require("screens.menu").open()
end
