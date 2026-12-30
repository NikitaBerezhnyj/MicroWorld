local dialog = require("screens.dialog")
local game = require("screens.game")
local params = require("sim.params")
local stack = require("screens.stack")
local widgets = require("ui.widgets")
local world = require("sim.world")

local SEED_DIGITS = 9
local TYPES = { "empty", "random", "rooms" }
local SIZES = { "small", "medium", "large" }
local COUNTS = {
    { name = "food", max = 2000, step = 50, default = params.food.start },
    { name = "herbivores", max = 300, step = 5, default = params.species.herbivore.start },
    { name = "predators", max = 60, step = 1, default = params.species.predator.start },
}

local function randomSeed()
    return tostring(love.math.random(0, 999999))
end

local newWorld = {}

function newWorld.new()
    local children, named = {}, {}
    local chosen = { walls = "empty", size = "medium" }

    local function add(name, widget)
        children[#children + 1] = widget
        if name then named[name] = widget end
        return widget
    end

    local function choice(setting, values, dy)
        add(nil, widgets.label({ dx = 32, dy = dy, w = 100, h = 44, key = "new_world." .. setting }))
        local buttons = {}
        for i, value in ipairs(values) do
            buttons[value] = add(value, widgets.button({
                dx = 140 + (i - 1) * 132, dy = dy, w = 124, h = 44, key = setting .. "." .. value,
                selected = chosen[setting] == value,
                onClick = function()
                    chosen[setting] = value
                    for other, button in pairs(buttons) do button.selected = other == value end
                end,
            }))
        end
    end

    choice("walls", TYPES, 68)
    choice("size", SIZES, 124)
    for i, count in ipairs(COUNTS) do
        add(count.name, widgets.slider({
            dx = 32, dy = 180 + (i - 1) * 56, w = 496, h = 48, key = "new_world." .. count.name,
            min = 0, max = count.max, step = count.step, value = count.default,
        }))
    end

    add(nil, widgets.label({ dx = 32, dy = 356, w = 100, h = 44, key = "new_world.seed" }))
    local seed = add("seed", widgets.field({
        dx = 140, dy = 356, w = 256, h = 44, value = randomSeed(), digits = SEED_DIGITS,
    }))
    add("reseed", widgets.button({
        dx = 404, dy = 356, w = 124, h = 44, key = "new_world.reseed",
        onClick = function() seed.value, seed.selected = randomSeed(), false end,
    }))

    add("back", widgets.button({ dx = 32, dy = 424, w = 160, h = 48, key = "back", onClick = stack.pop }))
    add("create", widgets.button({
        dx = 204, dy = 424, w = 324, h = 48, key = "new_world.create", primary = true,
        onClick = function()
            local settings = {
                walls = chosen.walls,
                size = chosen.size,
                -- an emptied field means any seed
                seed = tonumber(seed.value) or tonumber(randomSeed()),
            }
            for _, count in ipairs(COUNTS) do settings[count.name] = named[count.name].value end
            stack.reset(game.new(world.new(settings)))
        end,
    }))

    return dialog.new({ key = "menu.new_world", w = 560, h = 496, children = children, widgets = named })
end

return newWorld
