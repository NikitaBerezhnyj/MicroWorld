local bodies = require("render.bodies")
local params = require("sim.params")
local theme = require("ui.theme")
local walls = require("sim.walls")
local world = require("sim.world")

local floor, ceil, max, min, pi = math.floor, math.ceil, math.max, math.min, math.pi

local EFFECT_TIME = 0.6
local GROW_TIME = 0.4
-- a division is shown in two parts: the neck thins until it breaks, then the pair settles where it really is
local SPLIT_BREAK, SPLIT_END = 0.35, 0.8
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

local function ease(t)
    t = max(0, min(1, t))
    return t * t * (3 - 2 * t)
end

-- the living parent of a newborn: the child holds its genes as the nearest ancestor
local function parentOf(child, previous)
    for animal in pairs(previous) do
        if animal.genes == child.ancestors[1] then return animal end
    end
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
        if not previous[animal] then
            local parent = parentOf(animal, previous)
            if parent then
                -- across the way the parent is going, so that both halves stay in sight
                self.splits[animal] = {
                    parent = parent, age = 0,
                    x = -math.sin(parent.heading), y = math.cos(parent.heading),
                }
            else
                self:effect("birth", animal)
            end
        end
    end
    for child, split in pairs(self.splits) do
        if not alive[child] or not alive[split.parent] then self.splits[child] = nil end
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
    for child, split in pairs(self.splits) do
        split.age = split.age + dt
        if split.age >= SPLIT_END then self.splits[child] = nil end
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

-- pulls a dividing pair apart, joined by a neck until it breaks
local function divide(split, parent, child)
    local age = split.age
    child.scale, child.radius = 1, child.animal.genes.size
    local bonded = false
    for _, other in ipairs(child.animal.bonds) do
        if other == parent.animal then bonded = true end
    end
    local open = ease(age / SPLIT_BREAK)
    if bonded then
        -- a colony already holds them apart and draws the neck: the child only has to grow out
        child.x = parent.x + (child.x - parent.x) * open
        child.y = parent.y + (child.y - parent.y) * open
        return
    end
    local apart = 1.25 * child.radius * open * (1 - ease((age - SPLIT_BREAK) / (SPLIT_END - SPLIT_BREAK)))
    parent.x, parent.y = parent.x - split.x * apart, parent.y - split.y * apart
    child.x, child.y = child.x + split.x * apart, child.y + split.y * apart
    -- the two may already be heading apart, which would draw the neck out into a long line
    local reach = 3 * child.radius
    if age < SPLIT_BREAK and (child.x - parent.x) ^ 2 + (child.y - parent.y) ^ 2 < reach * reach then
        child.neck = { to = parent, width = 1 - open * open }
    end
end

function Scene:drawAnimals(alpha, left, top, right, bottom)
    local partners = {}
    for child, split in pairs(self.splits) do
        partners[child] = partners[child] or {}
        partners[split.parent] = partners[split.parent] or {}
        table.insert(partners[child], split.parent)
        table.insert(partners[split.parent], child)
    end

    local drawn = {}
    for _, animal in ipairs(self.state.animals) do
        if not drawn[animal] then
            -- a colony, together with whatever is dividing off any of its cells
            local cells, queue, seen = { of = {} }, { animal }, false
            drawn[animal] = true
            local i = 1
            while queue[i] do
                local member = queue[i]
                local cell = self:cell(member, alpha)
                cells[i], cells.of[member] = cell, cell
                for _, list in ipairs({ member.bonds, partners[member] }) do
                    for _, other in ipairs(list) do
                        if not drawn[other] then
                            drawn[other] = true
                            queue[#queue + 1] = other
                        end
                    end
                end
                i = i + 1
            end
            for _, cell in ipairs(cells) do
                local split = self.splits[cell.animal]
                if split then divide(split, cells.of[split.parent], cell) end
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
        splits = {},
    }, Scene)
end

return scene
