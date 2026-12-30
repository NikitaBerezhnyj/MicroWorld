local dialog = require("screens.dialog")
local i18n = require("i18n")
local params = require("sim.params")
local slots = require("slots")
local stack = require("screens.stack")
local widgets = require("ui.widgets")

local floor = math.floor

local function describe(slot, world)
    if world == nil then return i18n.t("slots.empty", slot) end
    if world == false then return i18n.t("slots.damaged", slot) end
    local seconds = floor(world.steps * params.step)
    return i18n.t("slots.world", slot, floor(seconds / 60), seconds % 60, #world.animals)
end

local function confirm(overwrite)
    stack.push(dialog.column("slots.confirm", {
        { "overwrite", "slots.overwrite", function()
            stack.pop()
            overwrite()
        end },
        { "cancel", "slots.cancel", stack.pop },
    }))
end

local saves = {}

-- saves the given world into a slot; without one, loads a world from a slot
function saves.new(state)
    local children, named = {}, {}
    for slot = 1, slots.count do
        local world = slots.read(slot)
        local button = widgets.button({
            dx = 40, dy = 80 + (slot - 1) * 64, w = 400, h = 52, text = describe(slot, world),
        })

        local function write()
            local written = slots.write(slot, state)
            world = slots.read(slot)
            button.text = written and describe(slot, world) or i18n.t("slots.failed", slot)
        end

        function button.onClick()
            if state then
                if world == nil then write() else confirm(write) end
            elseif world then
                -- required late: the game leads through its pause back here
                stack.reset(require("screens.game").new(world))
            end
        end

        children[slot], named["slot" .. slot] = button, button
    end

    local back = widgets.button({
        dx = 40, dy = 80 + slots.count * 64, w = 400, h = 52, key = "back", onClick = stack.pop,
    })
    children[#children + 1], named.back = back, back

    return dialog.new({
        key = state and "slots.save" or "slots.load",
        w = 480, h = 80 + (slots.count + 1) * 64 + 16, children = children, widgets = named,
    })
end

return saves
