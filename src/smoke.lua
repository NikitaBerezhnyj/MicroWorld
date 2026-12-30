local smoke = {}

local FRAMES = 30

smoke.scenarios = {
    boot = function() end,
    inspect = function() return require("smoke.inspect")() end,
    menus = function() return require("smoke.menus")() end,
    perf = function() return require("smoke.perf")() end,
    saves = function() return require("smoke.saves")() end,
    tools = function() return require("smoke.tools")() end,
    widgets = function() return require("smoke.widgets")() end,
    world = function() return require("smoke.world")() end,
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
    local check = scenario()

    local update, frames = love.update, 0
    love.update = function(dt)
        if update then update(dt) end
        frames = frames + 1
        if frames == FRAMES then
            if check then check() end
            love.event.quit(0)
        end
    end
end

return smoke
