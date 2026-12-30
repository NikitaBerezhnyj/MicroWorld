local colonies = require("sim.colonies")
local game = require("screens.game")
local params = require("sim.params")
local stack = require("screens.stack")
local walls = require("sim.walls")
local world = require("sim.world")

local state, screen

local function toScreen(x, y)
    local view = screen.camera
    local width, height = love.graphics.getDimensions()
    return (x - view.x) * view.zoom + width / 2, (y - view.y) * view.zoom + height / 2
end

local function press(x, y) love.mousepressed(x, y, 1) end
local function release(x, y) love.mousereleased(x, y, 1) end

local function moveTo(x, y)
    love.mousemoved(x, y, 0, 0)
end

local function click(x, y)
    press(x, y)
    release(x, y)
end

local function clickButton(button)
    click(button.x + button.w / 2, button.y + button.h / 2)
end

-- a drag over the world between two world points, in one pointer jump
local function stroke(x1, y1, x2, y2)
    press(toScreen(x1, y1))
    moveTo(toScreen(x2 or x1, y2 or y1))
    release(toScreen(x2 or x1, y2 or y1))
end

local function choose(name)
    clickButton(screen.toolbar.tools[name])
    assert(screen.tool == name, "the toolbar did not choose " .. name)
end

local function run(seconds)
    for _ = 1, math.floor(seconds * 60 + 0.5) do love.update(1 / 60) end
end

local function count(species)
    local result = 0
    for _, animal in ipairs(state.animals) do
        if animal.species == species then result = result + 1 end
    end
    return result
end

local function wallRow(y, from, to)
    local present = 0
    local first, row = walls.cellAt(state, from, y)
    local last = walls.cellAt(state, to, y)
    for column = first, last do
        if walls.has(state, column, row) then present = present + 1 end
    end
    return present, last - first + 1
end

local function checkWalls()
    choose("wall")
    stroke(210, 210, 610, 210)
    local present, length = wallRow(210, 210, 610)
    assert(present == length, "the wall stroke has gaps")
    assert(state.wallCount == length, "the wall stroke painted elsewhere")

    choose("erase_wall")
    stroke(310, 210, 510, 210)
    assert(wallRow(210, 310, 510) == 0, "erasing left walls behind")
    assert(state.wallCount > 0, "erasing took walls outside the stroke")
    stroke(210, 210, 610, 210)
    assert(state.wallCount == 0, "erasing did not remove every wall")

    choose("wall")
    press(toScreen(210, 410))
    love.keypressed("escape")
    release(toScreen(210, 410))
    love.keypressed("escape")
    moveTo(toScreen(610, 410))
    run(0.1)
    assert(state.wallCount == 1, "a stroke survived the pause screen")
    choose("erase_wall")
    stroke(210, 410)
end

local function checkBrushes()
    choose("food")
    stroke(300, 300)
    local stamped = #state.food
    assert(stamped > 0, "the food brush added nothing")
    stroke(300, 300, 700, 300)
    assert(#state.food > stamped + 10, "dragging the food brush added too little")

    choose("herbivore")
    stroke(300, 450)
    assert(count("herbivore") == 1, "a click did not add one herbivore")
    moveTo(toScreen(320, 450))
    assert(count("herbivore") == 1, "a released brush kept adding")
    stroke(400, 450, 610, 450)
    assert(count("herbivore") == 7, "herbivores are not spaced by the distance dragged")

    choose("predator")
    stroke(900, 450)
    assert(count("predator") == 1, "a click did not add one predator")

    choose("remove")
    local stays = assert(world.addAnimal(state, "herbivore", 1100, 150))
    local goes = assert(world.addAnimal(state, "herbivore", 1000, 150))
    colonies.bond(stays, goes)
    stroke(1000, 150)
    assert(state.animals[#state.animals] == stays and #stays.bonds == 0,
        "removing a colony member went wrong")
    stroke(200, 450, 950, 450)
    assert(#state.animals == 1, "the remove brush left animals in its way")
    local before = #state.food
    stroke(280, 300, 720, 300)
    assert(#state.food < before - stamped, "the remove brush left food in its way")
end

local function checkSpeeds()
    local probe = state.animals[1]
    local function aged(seconds, dt)
        probe.age, probe.energy = 0, params.species.herbivore.energy
        if dt then love.update(dt) else run(seconds) end
        return probe.age
    end
    local function close(value, expected)
        return math.abs(value - expected) < 1.5 * params.step
    end

    for _, speed in ipairs({ 16, 4, 1 }) do
        clickButton(screen.toolbar.speeds[speed])
        assert(close(aged(1), speed), "wrong pace at speed " .. speed)
    end

    for _, hotkey in ipairs({ { "x", 4 }, { "c", 16 }, { "z", 1 } }) do
        local key, speed = unpack(hotkey)
        love.keypressed(key)
        assert(screen.speed == speed, "hotkey " .. key .. " did not set the speed")
    end
    assert(close(aged(nil, 5), 4 * params.step), "a slow frame piled up steps")
    love.keypressed("c")
    assert(close(aged(nil, 5), 16 * params.step), "the cap on steps per frame did not hold")

    screen.budget = 0
    assert(close(aged(nil, 1 / 60), params.step), "a spent time budget did not end the frame")
    assert(screen.pending < params.step, "dropped steps were saved up")
    screen.budget = math.huge

    for _, toggle in ipairs({
        function() clickButton(screen.toolbar.pause) end,
        function() love.keypressed("space") end,
    }) do
        toggle()
        assert(screen.paused and aged(1) == 0, "the world ran while paused")
        toggle()
        assert(not screen.paused and aged(1) > 0, "the pause did not end")
    end

    love.keypressed("space")
    choose("food")
    local before = #state.food
    stroke(640, 150)
    assert(#state.food > before, "tools do not work while paused")
    clickButton(screen.toolbar.speeds[1])
    assert(not screen.paused, "choosing a speed did not end the pause")
end

local function checkGrowth()
    local slider, panel = screen.toolbar.slider, screen.toolbar.panel
    local food = #state.food
    local y = slider.y + slider.h - 11
    press(slider.x + slider.w / 2, y)
    moveTo(0, 100)
    release(0, 100)
    assert(state.foodGrowth == 0, "the slider did not stop food growth")
    click(panel.x + 3, panel.y + 3)
    assert(#state.food == food, "a press on the toolbar painted the world")
    run(2)
    assert(#state.food <= food, "food grew with the growth at zero")

    press(slider.x + slider.w / 2, y)
    moveTo(slider.x + slider.w * 2, 100)
    release(slider.x + slider.w * 2, 100)
    assert(state.foodGrowth == slider.max, "the slider did not speed food growth up")
    food = #state.food
    love.keypressed("x")
    run(2)
    assert(#state.food > food, "food did not grow")
end

local function checkHotkeys()
    for i, name in ipairs({ "wall", "erase_wall", "food", "herbivore", "predator", "remove" }) do
        screen.tool = nil
        love.keypressed(tostring(i))
        assert(screen.tool == name, "hotkey " .. i .. " did not choose " .. name)
        love.draw()
    end
    love.keypressed("6")
    assert(not screen.tool, "choosing the active tool did not put it away")
    local animals, food = #state.animals, #state.food
    stroke(640, 360, 700, 360)
    assert(#state.animals == animals and #state.food == food and state.wallCount == 0,
        "a press without a tool changed the world")
end

return function()
    -- an empty world, so that everything in it comes from the tools
    state = world.new({ seed = 5, size = "small", food = 0 })
    screen = game.new(state)
    stack.push(screen)
    screen.budget = math.huge
    screen.camera.zoom = 1
    screen.camera:clamp()

    checkWalls()
    checkBrushes()
    checkSpeeds()
    checkGrowth()
    checkHotkeys()
    love.keypressed("3")
    moveTo(toScreen(640, 200))
end
