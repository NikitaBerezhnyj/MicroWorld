local dialog = require("screens.dialog")
local saves = require("screens.saves")
local settings = require("screens.settings")
local stack = require("screens.stack")

local pause = {}

function pause.new(state)
    return dialog.column("pause.title", {
        { "resume", "pause.resume", stack.pop },
        { "save", "pause.save", function() stack.push(saves.new(state)) end },
        { "load", "menu.load", function() stack.push(saves.new()) end },
        { "settings", "menu.settings", function() stack.push(settings.new()) end },
        -- required late: the menu leads through the game back to this pause
        { "menu", "pause.menu", function() require("screens.menu").open() end },
    })
end

return pause
