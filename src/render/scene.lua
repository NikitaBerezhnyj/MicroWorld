local bodies = require("render.bodies")
local colonies = require("sim.colonies")
local params = require("sim.params")
local theme = require("ui.theme")
local walls = require("sim.walls")
local world = require("sim.world")

local floor, ceil, max, min, pi = math.floor, math.ceil, math.max, math.min, math.pi

local EFFECT_TIME = 0.6
local GROW_TIME = 0.4
-- how far a flagellum can reach outside the screen from a body that is off it
local MARGIN = 50
-- radians per second; a body whose course flips back and forth must not shake its head with it
local TURN_RATE = 6

local colors = theme.colors

local Scene = {}
Scene.__index = Scene

local function weak()
    return setmetatable({}, { __mode = "k" })
end

function Scene:effect(kind, animal)
    self.effects[#self.effects + 1] = {
        kind = kind, age = 0, species = animal.species,
        x = animal.x, y = animal.y, radius = animal.genes.size,
    }
end

-- one simulation step, remembering what is needed to draw the change smoothly
function Scene:step()
    local before = self.state.animals
    local previous = weak()
    for _, animal in ipairs(before) do
        previous[animal] = { x = animal.x, y = animal.y }
    end
    world.step(self.state)
    self.previous = previous

    local alive = {}
    for _, animal in ipairs(self.state.animals) do
        alive[animal] = true
        if not previous[animal] then self:effect("birth", animal) end
    end
    for _, animal in ipairs(before) do
        if not alive[animal] then self:effect(animal.eaten and "eaten" or "death", animal) end
    end
end

function Scene:update(dt)
    self.time = self.time + dt
    for i = #self.effects, 1, -1 do
        local effect = self.effects[i]
        effect.age = effect.age + dt
        if effect.age >= EFFECT_TIME then table.remove(self.effects, i) end
    end
    for _, animal in ipairs(self.state.animals) do
        local shown = self.headings[animal] or animal.heading
        local turn = (animal.heading - shown + pi) % (2 * pi) - pi
        local limit = TURN_RATE * dt
        self.headings[animal] = shown + max(-limit, min(limit, turn * min(1, 10 * dt)))
    end
end

local function visible(x, y, left, top, right, bottom)
    return x > left - MARGIN and x < right + MARGIN and y > top - MARGIN and y < bottom + MARGIN
end

function Scene:drawFood(left, top, right, bottom)
    local radius = params.food.radius
    local r, g, b = colors.food[1], colors.food[2], colors.food[3]
    for _, plant in ipairs(self.state.food) do
        if visible(plant.x, plant.y, left, top, right, bottom) then
            local grown = 1 - (plant.unripe or 0) / params.food.ripen
            love.graphics.setColor(r, g, b, plant.unripe and 0.75 or 1)
            love.graphics.circle("fill", plant.x, plant.y, radius * (0.4 + 0.6 * grown))
        end
    end
end

function Scene:drawWalls(left, top, right, bottom)
    local state, size = self.state, params.wall.cell
    if state.wallCount == 0 then return end
    love.graphics.setColor(colors.wall)
    for row = max(0, floor(top / size) - 1), ceil(bottom / size) do
        for column = max(0, floor(left / size) - 1), ceil(right / size) do
            if walls.has(state, column, row) then
                local x, y = column * size, row * size
                love.graphics.rectangle("fill", x, y, size, size, 6)
                -- bridges join neighbouring cells into one rounded shape
                if walls.has(state, column + 1, row) then
                    love.graphics.rectangle("fill", x + size / 2, y, size, size)
                end
                if walls.has(state, column, row + 1) then
                    love.graphics.rectangle("fill", x, y + size / 2, size, size)
                end
            end
        end
    end
end

-- where an animal is drawn; alpha is how far the frame is from the previous step to the current one
function Scene:position(animal, alpha)
    local from = self.previous[animal] or animal
    return from.x + (animal.x - from.x) * alpha, from.y + (animal.y - from.y) * alpha
end

function Scene:cell(animal, alpha)
    local x, y = self:position(animal, alpha)
    local scale = min(1, 0.35 + 0.65 * animal.age / GROW_TIME)
    return {
        animal = animal,
        x = x,
        y = y,
        heading = self.headings[animal] or animal.heading,
        radius = animal.genes.size * scale,
        scale = scale,
    }
end

function Scene:drawAnimals(alpha, left, top, right, bottom)
    local drawn = {}
    for _, animal in ipairs(self.state.animals) do
        if not drawn[animal] then
            local cells, seen = { of = {} }, false
            for i, member in ipairs(colonies.members(animal)) do
                drawn[member] = true
                local cell = self:cell(member, alpha)
                cells[i], cells.of[member] = cell, cell
                seen = seen or visible(cell.x, cell.y, left, top, right, bottom)
            end
            if seen then bodies.draw(cells, self.time) end
        end
    end
end

function Scene:drawEffects()
    for _, effect in ipairs(self.effects) do
        local progress = effect.age / EFFECT_TIME
        local color = colors[effect.species]
        love.graphics.setColor(color[1], color[2], color[3], 1 - progress)
        if effect.kind == "birth" then
            love.graphics.setLineWidth(2)
            love.graphics.circle("line", effect.x, effect.y, effect.radius * (1 + 2 * progress))
        elseif effect.kind == "eaten" then
            for i = 1, 6 do
                local angle = i * pi / 3
                local reach = effect.radius * (0.5 + 2.5 * progress)
                love.graphics.circle("fill", effect.x + math.cos(angle) * reach,
                    effect.y + math.sin(angle) * reach, effect.radius * 0.35 * (1 - progress))
            end
        else
            -- a death of hunger or age fades to grey and shrinks
            love.graphics.setColor(colors.dead[1], colors.dead[2], colors.dead[3], 0.8 * (1 - progress))
            love.graphics.circle("fill", effect.x, effect.y, effect.radius * (1 - 0.6 * progress))
        end
    end
end

function Scene:drawSelection(animal, alpha, zoom)
    local x, y = self:position(animal, alpha)
    for _, stroke in ipairs({ { colors.panel, 5 }, { colors.marker, 2 } }) do
        love.graphics.setColor(stroke[1])
        love.graphics.setLineWidth(stroke[2] / zoom)
        love.graphics.circle("line", x, y, animal.genes.size + 7)
    end
end

function Scene:draw(camera, alpha, selected)
    local left, top, right, bottom = camera:bounds()
    love.graphics.clear(colors.outside)
    camera:attach()
    love.graphics.setColor(colors.background)
    love.graphics.rectangle("fill", 0, 0, self.state.width, self.state.height)
    self:drawFood(left, top, right, bottom)
    self:drawWalls(left, top, right, bottom)
    self:drawAnimals(alpha, left, top, right, bottom)
    self:drawEffects()
    if selected then self:drawSelection(selected, alpha, camera.zoom) end
    camera:detach()
end

local scene = {}

function scene.new(state)
    return setmetatable({
        state = state,
        time = 0,
        effects = {},
        previous = weak(),
        headings = weak(),
    }, Scene)
end

return scene
