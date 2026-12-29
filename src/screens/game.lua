local camera = require("render.camera")
local params = require("sim.params")
local pause = require("screens.pause")
local scene = require("render.scene")
local stack = require("screens.stack")
local world = require("sim.world")

local min = math.min

local START_ZOOM = 1.8
local WHEEL_ZOOM = 1.15
-- screen pixels per second
local KEY_SPEED = 600
-- a slow frame slows the game down instead of piling up steps
local MAX_FRAME = 4 * params.step
local MAX_STEPS = 16
-- seconds a frame may spend on the simulation before the rest of its steps are dropped
local STEP_BUDGET = 0.01
local SPEED_KEYS = { z = 1, x = 4, c = 16 }

local PAN_KEYS = {
    { "left", "a", -1, 0 },
    { "right", "d", 1, 0 },
    { "up", "w", 0, -1 },
    { "down", "s", 0, 1 },
}

local Game = {}
Game.__index = Game

function Game:update(dt)
    for _, pan in ipairs(PAN_KEYS) do
        if love.keyboard.isDown(pan[1], pan[2]) then
            self.camera:pan(pan[3] * KEY_SPEED * dt, pan[4] * KEY_SPEED * dt)
        end
    end
    if not self.paused then self:advance(dt) end
    self.scene:update(dt)
end

function Game:advance(dt)
    self.pending = min(self.pending + min(dt, MAX_FRAME) * self.speed, MAX_STEPS * params.step)
    local deadline = love.timer.getTime() + self.budget
    while self.pending >= params.step do
        self.scene:step()
        self.pending = self.pending - params.step
        if love.timer.getTime() >= deadline then self.pending = self.pending % params.step end
    end
end

function Game:setSpeed(speed)
    self.speed, self.paused = speed, false
end

function Game:togglePause()
    self.paused = not self.paused
end

function Game:draw()
    -- the window may have changed its size
    self.camera:clamp()
    self.scene:draw(self.camera, self.pending / params.step)
end

-- the left button is left free for tools
function Game:mousepressed(_, _, button)
    if button == 2 or button == 3 then self.dragging = button end
end

function Game:mousereleased(_, _, button)
    if button == self.dragging then self.dragging = nil end
end

function Game:mousemoved(_, _, dx, dy)
    if self.dragging then self.camera:pan(-dx, -dy) end
end

function Game:wheelmoved(_, y)
    self.camera:zoomAt(WHEEL_ZOOM ^ y, love.mouse.getPosition())
end

function Game:keypressed(key)
    if key == "escape" then
        -- the release will go to the pause screen
        self.dragging = nil
        stack.push(pause.new())
    elseif key == "space" then
        self:togglePause()
    elseif SPEED_KEYS[key] then
        self:setSpeed(SPEED_KEYS[key])
    end
end

local game = {}

function game.standard(seed)
    return world.new({
        seed = seed,
        herbivores = params.species.herbivore.start,
        predators = params.species.predator.start,
    })
end

function game.new(state)
    return setmetatable({
        state = state,
        scene = scene.new(state),
        camera = camera.new(state.width, state.height, START_ZOOM),
        pending = 0,
        speed = 1,
        paused = false,
        budget = STEP_BUDGET,
    }, Game)
end

return game
