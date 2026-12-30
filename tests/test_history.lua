local params = require("sim.params")
local world = require("sim.world")

local function run(state, steps)
    for _ = 1, steps do world.step(state) end
end

-- a small world without animals, so that thousands of steps are cheap
local function quiet()
    return world.new({ seed = 2, width = 200, height = 200, food = 3 })
end

return {
    ["a new world has its first sample"] = function()
        local state = world.new({ seed = 2, food = 40, herbivores = 5, predators = 2 })
        local samples = state.history.samples
        assert(#samples == 1)
        assert(samples[1].food == 40 and samples[1].herbivore == 5 and samples[1].predator == 2)
    end,

    ["samples are taken once per interval"] = function()
        local state = quiet()
        local interval = params.history.interval
        run(state, interval - 1)
        assert(#state.history.samples == 1)
        run(state, 1)
        assert(#state.history.samples == 2)
        assert(state.history.samples[2].food == #state.food)
    end,

    ["a long history stays bounded and covers the whole life"] = function()
        local state = quiet()
        local first = state.history.samples[1]
        local cap, interval = params.history.samples, params.history.interval
        for _ = 1, cap * interval * 5 do
            world.step(state)
            assert(#state.history.samples <= cap)
        end
        local record = state.history
        assert(record.samples[1] == first, "the beginning was lost")
        assert(record.interval == interval * 8, record.interval)
        assert(#record.samples == math.floor(state.steps / record.interval) + 1, "uneven samples")
    end,
}
