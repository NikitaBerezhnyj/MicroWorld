local params = require("sim.params")

local history = {}

-- the population now; the same shape as a stored sample
function history.count(state)
    local result = { food = #state.food, herbivore = 0, predator = 0 }
    for _, animal in ipairs(state.animals) do
        result[animal.species] = result[animal.species] + 1
    end
    return result
end

-- samples[i] was taken at step (i - 1) * interval
function history.new()
    return { interval = params.history.interval, samples = {} }
end

-- a full history drops every other sample, so it stays bounded and still covers the whole life
function history.record(state)
    local record = state.history
    if state.steps % record.interval ~= 0 then return end
    local samples = record.samples
    samples[#samples + 1] = history.count(state)
    if #samples <= params.history.samples then return end
    local kept = {}
    for i = 1, #samples, 2 do kept[#kept + 1] = samples[i] end
    record.samples, record.interval = kept, record.interval * 2
end

return history
