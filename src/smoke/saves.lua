local menu = require("screens.menu")
local save = require("sim.save")
local slots = require("slots")
local stack = require("screens.stack")
local world = require("sim.world")

local function click(name)
    -- places are those of the last drawn frame, as for a player
    love.draw()
    local widget = assert(stack.top().widgets[name], "no widget " .. name)
    local x, y = widget.x + widget.w / 2, widget.y + widget.h / 2
    love.mousemoved(x, y, 0, 0)
    love.mousepressed(x, y, 1)
    love.mousereleased(x, y, 1)
end

local function run(seconds)
    for _ = 1, math.floor(seconds * 60 + 0.5) do love.update(1 / 60) end
end

local function screenshot(name)
    love.draw()
    love.graphics.captureScreenshot(name .. ".png")
    love.graphics.present()
end

local function fits(name)
    love.draw()
    local width, height = love.graphics.getDimensions()
    local panel = stack.top().panel
    assert(panel.x >= 0 and panel.y >= 0 and panel.x + panel.w <= width and panel.y + panel.h <= height,
        name .. " does not fit the window")
end

local function contents(slot)
    return love.filesystem.read(slots.file(slot))
end

local function label(slot)
    return stack.top().widgets["slot" .. slot].text
end

local function play(settings)
    local screen = require("screens.game").new(world.new(settings))
    screen.budget = math.huge
    stack.reset(screen)
    return screen
end

local function checkSaving()
    local screen = play({ seed = 9, walls = "rooms", herbivores = 30, predators = 4 })
    screen:setSpeed(4)
    run(2)
    love.keypressed("escape")
    click("save")
    assert(label(1):find("empty"), "a fresh slot is not empty")
    click("slot1")
    local saved = contents(1)
    assert(saved == save.encode(screen.state), "the slot does not hold the world")
    assert(label(1):find("animals"), "the slot still looks empty")

    click("back")
    click("resume")
    run(2)
    love.keypressed("escape")
    click("save")
    click("slot1")
    fits("the confirmation")
    click("cancel")
    assert(contents(1) == saved, "cancelling overwrote the slot")
    click("slot1")
    love.keypressed("escape")
    assert(contents(1) == saved, "Esc overwrote the slot")
    click("slot1")
    click("overwrite")
    local newer = contents(1)
    assert(newer ~= saved and newer == save.encode(screen.state), "confirming did not overwrite")

    menu.open()
    click("load")
    click("slot2")
    assert(stack.top().widgets.slot2, "an empty slot was loaded")
    click("slot1")
    local loaded = assert(stack.top().state, "the slot did not load")
    assert(save.encode(loaded) == newer, "the loaded world differs from the saved one")
    stack.top().budget = math.huge
    run(1)
    assert(loaded.steps > screen.state.steps, "the loaded world stands still")
    love.draw()
end

local function checkDamaged()
    love.filesystem.write(slots.file(2), "nonsense")
    love.filesystem.write(slots.file(3), contents(1):sub(1, 500))
    menu.open()
    click("load")
    assert(label(2):find("damaged") and label(3):find("damaged"), "damage was not noticed")
    fits("the load screen")
    screenshot("load")
    click("slot2")
    click("slot3")
    assert(stack.top().widgets.slot3, "a damaged slot was loaded")

    play({ seed = 1, herbivores = 5 })
    love.keypressed("escape")
    click("save")
    click("slot2")
    click("overwrite")
    assert(slots.read(2), "a damaged slot could not be overwritten")
end

local function starve(state)
    for _, animal in ipairs(state.animals) do animal.age = animal.lifespan end
end

local function checkExtinction()
    local settings = { seed = 3, walls = "random", size = "small", herbivores = 20, predators = 3 }
    local first = save.encode(world.new(settings))
    local screen = play(settings)
    screen:setSpeed(16)
    run(1)
    assert(stack.top() == screen, "a living world was summed up")
    starve(screen.state)
    run(0.1)
    local panel = stack.top()
    assert(panel.widgets and panel.widgets.again, "no summary after the extinction")
    local steps, food, lifetime = screen.state.steps, #screen.state.food, screen.state.extinctAt
    run(3)
    assert(screen.state.steps > steps and #screen.state.food > food, "food stopped growing")
    assert(screen.state.extinctAt == lifetime and stack.top() == panel, "the summary changed")
    fits("the summary")
    screenshot("summary")

    click("newWorld")
    assert(stack.top().widgets.create, "no new world form")
    click("back")
    assert(stack.top() == panel, "the form did not return to the summary")
    love.keypressed("escape")
    run(0.5)
    assert(stack.top() == screen, "a closed summary came back")

    love.keypressed("escape")
    click("save")
    click("slot3")
    click("overwrite")
    menu.open()
    click("load")
    click("slot3")
    run(0.1)
    assert(stack.top().widgets.again, "a loaded extinct world has no summary")
    click("again")
    assert(save.encode(stack.top().state) == first, "the same world did not come back")

    play({ seed = 1 })
    run(0.5)
    assert(stack.top().state, "a world that started empty was summed up")
end

return function()
    -- away from the player's own slots
    love.filesystem.setIdentity("MicroWorld-smoke")
    for slot = 1, slots.count do love.filesystem.remove(slots.file(slot)) end

    checkSaving()
    checkDamaged()
    checkExtinction()

    local width, height = love.graphics.getDimensions()
    love.window.updateMode(1000, 560)
    love.event.pump()
    menu.open()
    click("load")
    fits("the load screen, resized")
    local screen = play({ seed = 3, herbivores = 3 })
    starve(screen.state)
    run(0.1)
    fits("the summary, resized")
    screenshot("summary-small")
    love.window.updateMode(width, height)
    love.event.pump()
end
