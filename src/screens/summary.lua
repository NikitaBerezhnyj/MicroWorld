local dialog = require("screens.dialog")
local graph = require("ui.graph")
local i18n = require("i18n")
local params = require("sim.params")
local stack = require("screens.stack")
local widgets = require("ui.widgets")
local world = require("sim.world")

local floor = math.floor

local summary = {}

-- shown over a game whose animals are gone; the world under it goes on living
function summary.new(game)
    local state = game.state
    local seconds = floor(state.extinctAt * params.step)
    local lifetime = widgets.label({
        dx = 40, dy = 64, w = 420, h = 32,
        text = i18n.t("summary.lifetime", floor(seconds / 60), seconds % 60),
    })
    local plot = graph.new(state, params.step, { dx = 30, dy = 104, w = 440 })
    local newWorld = widgets.button({
        dx = 40, dy = 250, w = 180, h = 52, key = "menu.new_world",
        -- required late, like the game below: both lead back here
        onClick = function() stack.push(require("screens.new_world").new()) end,
    })
    local again = widgets.button({
        dx = 232, dy = 250, w = 228, h = 52, key = "summary.again", primary = true,
        onClick = function() stack.reset(require("screens.game").new(world.new(state.settings))) end,
    })

    local screen = dialog.new({
        key = "summary.title", w = 500, h = 326,
        children = { lifetime, plot, newWorld, again },
        widgets = { newWorld = newWorld, again = again },
    })
    screen.update = function(_, dt) game:live(dt) end
    return screen
end

return summary
