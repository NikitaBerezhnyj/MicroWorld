local backdrop = require("screens.backdrop")
local dialog = require("screens.dialog")
local stack = require("screens.stack")

local menu = {}

-- drops whatever was open and shows the main menu over a living world
function menu.open()
    -- required late: these lead through the game and its pause back to this menu
    local newWorld = require("screens.new_world")
    local saves = require("screens.saves")
    local settings = require("screens.settings")
    stack.reset(backdrop.new())
    stack.push(dialog.column("app.title", {
        { "newWorld", "menu.new_world", function() stack.push(newWorld.new()) end },
        { "load", "menu.load", function() stack.push(saves.new()) end },
        { "settings", "menu.settings", function() stack.push(settings.new()) end },
        { "quit", "menu.quit", function() love.event.quit() end },
    }, true))
end

return menu
