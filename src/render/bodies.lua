local params = require("sim.params")
local theme = require("ui.theme")

local cos, sin, pi, min, max = math.cos, math.sin, math.pi, math.min, math.max

local SPIKES = 11
-- seconds before the end of its life over which a body turns grey
local OLD = 12

local colors = theme.colors

local bodies = {}

-- reused: every body would otherwise make its own each frame
local tail, star = {}, {}

-- where a gene lies between its bounds, from 0 to 1
local function share(genes, name)
    local limit = params.genes[name]
    return (genes[name] - limit.min) / (limit.max - limit.min)
end

local function rimWidth(animal, radius)
    return radius * (0.08 + 0.42 * share(animal.genes, "stickiness"))
end

local function mix(from, to, t)
    if t <= 0 then return from end
    return { from[1] + (to[1] - from[1]) * t, from[2] + (to[2] - from[2]) * t, from[3] + (to[3] - from[3]) * t }
end

-- what tells that an animal will not last: a hungry body pales as if emptying, an old one greys
local function colour(cell)
    local animal = cell.animal
    local species = animal.species
    local hunger = max(0, 1 - animal.energy / params.species[species].starving)
    local age = max(0, min(1, 1 - (animal.lifespan - animal.age) / OLD))
    cell.fill = mix(mix(colors[species], colors.panel, 0.75 * hunger), colors.dead, 0.9 * age)
    cell.rim = mix(colors.rim[species], colors.dead, 0.75 * age)
end

-- the flagellum, its length showing speed, and the spikes showing caution
local function appendages(cell, time)
    local animal, radius = cell.animal, cell.radius
    local x, y, heading = cell.x, cell.y, cell.heading
    local forwardX, forwardY = cos(heading), sin(heading)

    -- an absolute length, so that a big body does not look like a fast one
    local length = 3 + 22 * share(animal.genes, "speed")
    for i = 0, 8 do
        local along = i / 8
        local back = radius * 0.8 + along * (length + radius * 0.2)
        -- the lifespan differs between animals, which keeps their tails out of step
        local wave = sin(time * 10 + animal.lifespan * 7 - along * 6) * along * 3
        tail[2 * i + 1] = x - forwardX * back - forwardY * wave
        tail[2 * i + 2] = y - forwardY * back + forwardX * wave
    end
    love.graphics.setColor(cell.fill)
    love.graphics.setLineWidth(min(2.2, radius * 0.4))
    love.graphics.line(tail)

    if not animal.genes.caution then return end
    local height = 6 * share(animal.genes, "caution") * cell.scale
    if height < 0.3 then return end
    love.graphics.setColor(cell.rim)
    local base = radius * 0.85
    -- all spikes as one star, much cheaper than a polygon each; a filled polygon is a fan
    -- from its first point, and the middle of the star is hidden under the body
    star[1], star[2] = x, y
    local n = 2
    local half = pi / SPIKES * 0.7
    local tip = radius + height
    for i = 0, SPIKES - 1 do
        local angle = heading + (i + 0.5) * 2 * pi / SPIKES
        star[n + 1], star[n + 2] = x + cos(angle - half) * base, y + sin(angle - half) * base
        star[n + 3], star[n + 4] = x + cos(angle) * tip, y + sin(angle) * tip
        star[n + 5], star[n + 6] = x + cos(angle + half) * base, y + sin(angle + half) * base
        n = n + 6
    end
    star[n + 1], star[n + 2] = star[3], star[4]
    love.graphics.polygon("fill", star)
end

local function eyes(cell)
    local x, y, heading, radius = cell.x, cell.y, cell.heading, cell.radius
    local eye = radius * (0.13 + 0.27 * share(cell.animal.genes, "sight"))
    local forwardX, forwardY = cos(heading), sin(heading)
    for side = -1, 1, 2 do
        local eyeX = x + forwardX * radius * 0.34 - forwardY * side * radius * 0.4
        local eyeY = y + forwardY * radius * 0.34 + forwardX * side * radius * 0.4
        love.graphics.setColor(colors.eye)
        love.graphics.circle("fill", eyeX, eyeY, eye)
        love.graphics.setColor(colors.pupil)
        love.graphics.circle("fill", eyeX + forwardX * eye * 0.3, eyeY + forwardY * eye * 0.3, eye * 0.55)
    end
end

local function necks(cells, shade, width)
    for _, cell in ipairs(cells) do
        love.graphics.setColor(cell[shade])
        local neck = cell.neck
        if neck then
            love.graphics.setLineWidth(width * min(cell.radius, neck.to.radius) * neck.width)
            love.graphics.line(cell.x, cell.y, neck.to.x, neck.to.y)
        end
        for _, other in ipairs(cell.animal.bonds) do
            local partner = cells.of[other]
            if partner then
                love.graphics.setLineWidth(width * min(cell.radius, partner.radius))
                love.graphics.line(cell.x, cell.y, (cell.x + partner.x) / 2, (cell.y + partner.y) / 2)
            end
        end
    end
end

-- cells is one animal or one whole colony: a list of {animal, x, y, heading, radius, scale},
-- with cells.of mapping each animal to its entry
function bodies.draw(cells, time)
    for _, cell in ipairs(cells) do colour(cell) end
    -- smooth lines cost about three times as much, and multisampling smooths them anyway
    love.graphics.setLineStyle("rough")
    for _, cell in ipairs(cells) do appendages(cell, time) end
    love.graphics.setLineStyle("smooth")

    necks(cells, "rim", 1.5)
    for _, cell in ipairs(cells) do
        love.graphics.setColor(cell.rim)
        love.graphics.circle("fill", cell.x, cell.y, cell.radius)
    end

    necks(cells, "fill", 0.8)
    for _, cell in ipairs(cells) do
        love.graphics.setColor(cell.fill)
        love.graphics.circle("fill", cell.x, cell.y, cell.radius - rimWidth(cell.animal, cell.radius))
    end

    for _, cell in ipairs(cells) do eyes(cell) end
end

return bodies
