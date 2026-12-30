local game = require("screens.game")
local params = require("sim.params")
local stack = require("screens.stack")
local world = require("sim.world")

local ORGANISMS = 500
-- milliseconds: 60 frames per second
local LIMIT = 16.6
local WARM_UP = 30

local function measure(speed, frames)
    -- more than the target, as some die while the frames are measured
    local state = world.new({ seed = 1, herbivores = 560, predators = 40 })
    local screen = game.new(state)
    stack.reset(screen)
    -- the whole world in view, so that nothing is culled away
    screen.camera.zoom = 0
    screen.camera:clamp()
    screen:setSpeed(speed)

    local start
    for frame = 1, WARM_UP + frames do
        if frame == WARM_UP + 1 then start = love.timer.getTime() end
        love.event.pump()
        -- a fixed dt, so that a quick frame does not get away with fewer steps
        love.update(1 / 60)
        love.graphics.origin()
        love.graphics.clear(love.graphics.getBackgroundColor())
        love.draw()
        love.graphics.present()
    end
    local average = (love.timer.getTime() - start) / frames * 1000
    local steps = state.steps / (WARM_UP + frames)
    print(("x%d: %.2f ms per frame, %.2f steps per frame, %d animals at the end")
        :format(speed, average, steps, #state.animals))
    return average, #state.animals
end

return function()
    love.window.setVSync(0)
    assert(love.window.getVSync() == 0, "vsync stayed on")
    local average, left = measure(1, 600)
    measure(16, 200)
    io.stdout:flush()
    assert(left >= ORGANISMS, ("only %d animals were left of %d"):format(left, ORGANISMS))
    assert(average <= LIMIT, ("a frame takes %.2f ms, over %.1f at %d steps per second")
        :format(average, LIMIT, 1 / params.step + 0.5))
end
