local stack = {}
local screens = {}

function stack.push(screen)
    screens[#screens + 1] = screen
end

function stack.pop()
    return table.remove(screens)
end

-- leaves the screen as the only one
function stack.reset(screen)
    screens = { screen }
end

function stack.top()
    return screens[#screens]
end

function stack.draw()
    for i, screen in ipairs(screens) do screen:draw(i == #screens) end
end

-- input goes to the top screen only; a covered one may keep living through updateCovered
function stack.update(dt)
    for i = 1, #screens - 1 do
        local screen = screens[i]
        if screen.updateCovered then screen:updateCovered(dt) end
    end
    local top = screens[#screens]
    if top and top.update then top:update(dt) end
end

for _, event in ipairs({ "mousemoved", "mousepressed", "mousereleased", "wheelmoved", "keypressed", "textinput" }) do
    stack[event] = function(...)
        local top = screens[#screens]
        if top and top[event] then top[event](top, ...) end
    end
end

return stack
