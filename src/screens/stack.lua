local stack = {}
local screens = {}

function stack.push(screen)
    screens[#screens + 1] = screen
end

function stack.pop()
    return table.remove(screens)
end

function stack.draw()
    for _, screen in ipairs(screens) do screen:draw() end
end

for _, event in ipairs({ "update", "mousemoved", "mousepressed", "mousereleased", "wheelmoved", "keypressed" }) do
    stack[event] = function(...)
        local top = screens[#screens]
        if top and top[event] then top[event](top, ...) end
    end
end

return stack
