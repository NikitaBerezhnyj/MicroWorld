local max, min = math.max, math.min

local MAX_ZOOM = 6

local Camera = {}
Camera.__index = Camera

-- an axis on which the whole world fits is centred, otherwise the view stays inside it
local function axis(centre, view, world)
    if view >= world then return world / 2 end
    return max(view / 2, min(world - view / 2, centre))
end

function Camera:clamp()
    local width, height = love.graphics.getDimensions()
    -- the strip at the bottom is covered, so the world is kept in view above it
    height = height - self.inset
    local shift = self.inset / 2
    local fit = min(width / self.width, height / self.height)
    self.zoom = max(min(fit, MAX_ZOOM), min(MAX_ZOOM, self.zoom))
    self.x = axis(self.x, width / self.zoom, self.width)
    shift = shift / self.zoom
    self.y = axis(self.y - shift, height / self.zoom, self.height) + shift
end

function Camera:toWorld(screenX, screenY)
    local width, height = love.graphics.getDimensions()
    return self.x + (screenX - width / 2) / self.zoom, self.y + (screenY - height / 2) / self.zoom
end

-- puts a world point in the middle of the uncovered part of the window
function Camera:focus(x, y)
    self.x, self.y = x, y + self.inset / 2 / self.zoom
    self:clamp()
end

-- moves the view by a distance in screen pixels
function Camera:pan(dx, dy)
    self.x, self.y = self.x + dx / self.zoom, self.y + dy / self.zoom
    self:clamp()
end

-- zooms so that the world point under the screen point stays there
function Camera:zoomAt(factor, screenX, screenY)
    local beforeX, beforeY = self:toWorld(screenX, screenY)
    self.zoom = self.zoom * factor
    self:clamp()
    local afterX, afterY = self:toWorld(screenX, screenY)
    self.x, self.y = self.x + beforeX - afterX, self.y + beforeY - afterY
    self:clamp()
end

-- the part of the world on screen: left, top, right, bottom
function Camera:bounds()
    local width, height = love.graphics.getDimensions()
    local left, top = self:toWorld(0, 0)
    local right, bottom = self:toWorld(width, height)
    return left, top, right, bottom
end

function Camera:attach()
    local width, height = love.graphics.getDimensions()
    love.graphics.push()
    love.graphics.translate(width / 2, height / 2)
    love.graphics.scale(self.zoom)
    love.graphics.translate(-self.x, -self.y)
end

function Camera:detach()
    love.graphics.pop()
end

local camera = {}

-- inset is the height of the interface over the bottom of the window
function camera.new(width, height, zoom, inset)
    local result = setmetatable({
        width = width, height = height, x = width / 2, y = height / 2, zoom = zoom, inset = inset or 0,
    }, Camera)
    result:clamp()
    return result
end

return camera
