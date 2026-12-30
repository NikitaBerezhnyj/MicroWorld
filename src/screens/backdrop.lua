local camera = require("render.camera")
local params = require("sim.params")
local scene = require("render.scene")
local world = require("sim.world")

local min, sin, cos = math.min, math.sin, math.cos

local ZOOM = 1.8
local MAX_STEPS = 4
-- radians per second of the slow tour of the camera
local DRIFT = 0.03

-- a world that lives behind the menu, with nobody touching it
local Backdrop = {}
Backdrop.__index = Backdrop

function Backdrop:restart()
    self.state = world.new({
        seed = love.math.random(0, 999999),
        herbivores = params.species.herbivore.start,
        predators = params.species.predator.start,
    })
    self.scene = scene.new(self.state)
    self.camera = camera.new(self.state.width, self.state.height, ZOOM)
    self.pending = 0
end

function Backdrop:updateCovered(dt)
    self.pending = min(self.pending + dt, MAX_STEPS * params.step)
    while self.pending >= params.step do
        self.scene:step()
        self.pending = self.pending - params.step
    end
    self.scene:update(dt)
    local angle = self.scene.time * DRIFT
    self.camera.x = self.state.width * (0.5 + 0.3 * sin(angle))
    self.camera.y = self.state.height * (0.5 - 0.3 * cos(angle))
    if #self.state.animals == 0 then self:restart() end
end

function Backdrop:draw()
    self.camera:clamp()
    self.scene:draw(self.camera, self.pending / params.step)
end

local backdrop = {}

function backdrop.new()
    local screen = setmetatable({}, Backdrop)
    screen:restart()
    return screen
end

return backdrop
