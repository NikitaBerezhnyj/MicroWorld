local save = require("sim.save")

local slots = {}

slots.count = 3

function slots.file(slot)
    return ("slot%d.sav"):format(slot)
end

-- the saved world; nil for an empty slot, false for a damaged one
function slots.read(slot)
    if not love.filesystem.getInfo(slots.file(slot)) then return nil end
    local text = love.filesystem.read(slots.file(slot))
    return text and save.decode(text) or false
end

function slots.write(slot, state)
    return love.filesystem.write(slots.file(slot), save.encode(state))
end

return slots
