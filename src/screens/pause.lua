local dialog = require("screens.dialog")
local settings = require("screens.settings")
local stack = require("screens.stack")

local pause = {}

function pause.new()
    return dialog.column("pause.title", {
        { "resume", "pause.resume", stack.pop },
        { "settings", "menu.settings", function() stack.push(settings.new()) end },
        -- required late: the menu leads through the game back to this pause
        { "menu", "pause.menu", function() require("screens.menu").open() end },
    })
end

return pause
