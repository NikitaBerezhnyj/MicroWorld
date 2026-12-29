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

for _, event in ipairs({ "update", "draw", "mousemoved", "mousepressed", "mousereleased" }) do
    love[event] = function(...) stack[event](...) end
end

function love.load()
    love.graphics.setBackgroundColor(theme.colors.background)
    if smoking then require("smoke").start(smokeName) end
end
