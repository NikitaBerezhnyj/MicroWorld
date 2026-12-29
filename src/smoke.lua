local smoke = {}

local FRAMES = 30

smoke.scenarios = {
    boot = function() end,
}

function smoke.installErrorHandler()
    love.errorhandler = function(message)
        io.stderr:write(debug.traceback(tostring(message), 2), "\n")
        io.stderr:flush()
        return function() return 1 end
    end
end

function smoke.start(name)
    local scenario = smoke.scenarios[name]
    if not scenario then
        error("unknown smoke scenario: " .. tostring(name), 0)
    end
    scenario()

    local update, frames = love.update, 0
    love.update = function(dt)
        if update then update(dt) end
        frames = frames + 1
        if frames == FRAMES then love.event.quit(0) end
    end
end

return smoke
