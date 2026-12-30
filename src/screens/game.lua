local camera = require("render.camera")
local graph = require("ui.graph")
local inspector = require("ui.inspector")
local params = require("sim.params")
local pause = require("screens.pause")
local scene = require("render.scene")
local stack = require("screens.stack")
local summary = require("screens.summary")
local theme = require("ui.theme")
local toolbar = require("ui.toolbar")
local world = require("sim.world")

local floor, max, min, sqrt = math.floor, math.max, math.min, math.sqrt

local START_ZOOM = 1.8
local WHEEL_ZOOM = 1.15
-- screen pixels per second
local KEY_SPEED = 600
-- a slow frame slows the game down instead of piling up steps
local MAX_FRAME = 4 * params.step
local MAX_STEPS = 16
-- seconds a frame may spend on the simulation before the rest of its steps are dropped
local STEP_BUDGET = 0.01
-- screen pixels by which a click may miss a body and still select it
local PICK_SLACK = 8

-- world units the pointer travels between two applications of a tool
local SPACING = {
    wall = params.wall.cell / 2,
    erase_wall = params.wall.cell / 2,
    food = 30,
    herbivore = 40,
    predator = 60,
    remove = params.brush.radius / 2,
}
-- tools that change nothing more when repeated, so they also apply right under the pointer
local EXACT = { wall = true, erase_wall = true, remove = true }

local PAN_KEYS = {
    { "left", "a", -1, 0 },
    { "right", "d", 1, 0 },
    { "up", "w", 0, -1 },
    { "down", "s", 0, 1 },
}

local SPEED_KEYS = {}
for _, speed in ipairs(toolbar.speeds) do SPEED_KEYS[speed.hotkey] = speed.value end

local Game = {}
Game.__index = Game

function Game:update(dt)
    for _, pan in ipairs(PAN_KEYS) do
        if love.keyboard.isDown(pan[1], pan[2]) then
            self.following = false
            self.camera:pan(pan[3] * KEY_SPEED * dt, pan[4] * KEY_SPEED * dt)
        end
    end
    self:paint()
    self:live(dt)
    -- once for every extinction, so that a closed summary stays closed
    local extinctAt = self.state.extinctAt
    if extinctAt and extinctAt ~= self.reported then
        self.reported = extinctAt
        self:cover(summary.new(self))
    end
end

-- what goes on in the world even while the summary covers the game
function Game:live(dt)
    if not self.paused then self:advance(dt) end
    self.scene:update(dt)
    self:track()
end

function Game:cover(screen)
    -- the releases will go to the screen above
    self.dragging, self.stroke = nil, nil
    self.toolbar:release()
    self.inspector:release()
    stack.push(screen)
end

function Game:alpha()
    return self.pending / params.step
end

function Game:select(animal)
    self.selected, self.following = animal, false
    self.inspector:show(animal)
end

function Game:toggleFollow()
    self.following = not self.following
end

-- lets go of an animal that has left the world and keeps the camera on a followed one
function Game:track()
    local selected = self.selected
    if not selected then return end
    for _, animal in ipairs(self.state.animals) do
        if animal == selected then
            if self.following then self.camera:focus(self.scene:position(selected, self:alpha())) end
            return
        end
    end
    self:select(nil)
end

-- the animal drawn closest to a screen point, if the point is on or just beside its body
function Game:animalAt(screenX, screenY)
    local x, y = self.camera:toWorld(screenX, screenY)
    local alpha, slack = self:alpha(), PICK_SLACK / self.camera.zoom
    local found, best = nil, math.huge
    for _, animal in ipairs(self.state.animals) do
        local animalX, animalY = self.scene:position(animal, alpha)
        local gap = sqrt((animalX - x) ^ 2 + (animalY - y) ^ 2) - animal.genes.size
        if gap <= slack and gap < best then found, best = animal, gap end
    end
    return found
end

function Game:overInterface(x, y)
    return self.toolbar:contains(x, y) or self.graph:contains(x, y) or self.inspector:contains(x, y)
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

-- choosing the active tool again puts it away
function Game:selectTool(name)
    self.tool = self.tool ~= name and name or nil
    self.stroke = nil
end

function Game:setFoodGrowth(factor)
    world.setFoodGrowth(self.state, factor)
end

function Game:apply(tool, x, y)
    if tool == "wall" or tool == "erase_wall" then
        world.setWall(self.state, x, y, tool == "wall")
    elseif tool == "remove" then
        world.removeAt(self.state, x, y, params.brush.radius)
    else
        world.sprinkle(self.state, tool, x, y, params.brush.radius)
    end
end

-- carries the held tool along the way the pointer has gone over the world
function Game:paint()
    local stroke = self.stroke
    if not stroke or self:overInterface(self.pointerX, self.pointerY) then return end
    local tool = self.tool
    local x, y = self.camera:toWorld(self.pointerX, self.pointerY)
    if not stroke.x then
        stroke.x, stroke.y = x, y
        return self:apply(tool, x, y)
    end
    local spacing = SPACING[tool]
    local dx, dy = x - stroke.x, y - stroke.y
    local distance = sqrt(dx * dx + dy * dy)
    local ux, uy = dx / max(distance, spacing), dy / max(distance, spacing)
    for _ = 1, floor(distance / spacing) do
        stroke.x, stroke.y = stroke.x + ux * spacing, stroke.y + uy * spacing
        self:apply(tool, stroke.x, stroke.y)
    end
    if EXACT[tool] then self:apply(tool, x, y) end
end

-- the outline of what the held tool would touch
function Game:drawPointer()
    local x, y = self.pointerX, self.pointerY
    if not self.tool or not x or self:overInterface(x, y) then return end
    local zoom = self.camera.zoom
    for _, stroke in ipairs({ { theme.colors.panel, 4 }, { theme.colors.marker, 2 } }) do
        love.graphics.setColor(stroke[1])
        love.graphics.setLineWidth(stroke[2])
        if self.tool == "wall" or self.tool == "erase_wall" then
            local size = params.wall.cell
            local worldX, worldY = self.camera:toWorld(x, y)
            local left, top = floor(worldX / size) * size, floor(worldY / size) * size
            love.graphics.rectangle("line", x + (left - worldX) * zoom, y + (top - worldY) * zoom,
                size * zoom, size * zoom, 4)
        else
            love.graphics.circle("line", x, y, params.brush.radius * zoom)
        end
    end
end

function Game:draw()
    -- the window may have changed its size
    self.camera:clamp()
    self.scene:draw(self.camera, self:alpha(), self.selected)
    self:drawPointer()
    self.graph:draw()
    self.inspector:draw(self.following)
    self.toolbar:draw()
end

-- a press belongs to whatever it landed on until the button is released
function Game:mousepressed(x, y, button)
    self.pointerX, self.pointerY = x, y
    if button == 2 or button == 3 then
        self.dragging = button
    elseif self.toolbar:contains(x, y) then
        self.toolbar:mousepressed(x, y, button)
    elseif self.inspector:contains(x, y) then
        self.inspector:mousepressed(x, y, button)
    elseif self.graph:contains(x, y) then
        self.graph:mousepressed(x, y, button)
    elseif button ~= 1 then
        return
    elseif self.tool then
        self.stroke = {}
        self:paint()
    else
        self:select(self:animalAt(x, y))
    end
end

function Game:mousereleased(x, y, button)
    self.toolbar:mousereleased(x, y, button)
    self.inspector:mousereleased(x, y, button)
    if button == 1 then self.stroke = nil end
    if button == self.dragging then self.dragging = nil end
end

function Game:mousemoved(x, y, dx, dy)
    self.pointerX, self.pointerY = x, y
    self.toolbar:mousemoved(x, y)
    self.inspector:mousemoved(x, y)
    if self.dragging then
        self.following = false
        self.camera:pan(-dx, -dy)
    end
    self:paint()
end

function Game:wheelmoved(_, y)
    self.camera:zoomAt(WHEEL_ZOOM ^ y, love.mouse.getPosition())
end

function Game:keypressed(key)
    if key == "escape" then
        self:cover(pause.new(self.state))
    elseif key == "space" then
        self:togglePause()
    elseif key == "g" then
        self.graph:toggle()
    elseif SPEED_KEYS[key] then
        self:setSpeed(SPEED_KEYS[key])
    elseif toolbar.tools[tonumber(key)] then
        self:selectTool(toolbar.tools[tonumber(key)])
    end
end

local game = {}

function game.new(state)
    local screen = setmetatable({
        state = state,
        scene = scene.new(state),
        camera = camera.new(state.width, state.height, START_ZOOM, toolbar.height),
        foodGrowth = state.foodGrowth,
        pending = 0,
        speed = 1,
        paused = false,
        following = false,
        budget = STEP_BUDGET,
    }, Game)
    screen.toolbar = toolbar.new(screen)
    screen.graph = graph.new(state, params.step)
    screen.inspector = inspector.new(function() screen:toggleFollow() end)
    return screen
end

return game
