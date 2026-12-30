local menu = require("screens.menu")
local params = require("sim.params")
local stack = require("screens.stack")

local MIN_W, MIN_H = 1000, 560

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

local function onMenu()
    local top = stack.top()
    return top.root and top.widgets.newWorld ~= nil
end

local function inGame()
    return stack.top().state ~= nil
end

-- the panel is centred, inside the window, and its widgets do not cover each other
local function checkLayout(name)
    love.draw()
    local width, height = love.graphics.getDimensions()
    local panel = stack.top().panel
    assert(math.abs(panel.x * 2 + panel.w - width) <= 1 and math.abs(panel.y * 2 + panel.h - height) <= 1,
        name .. " is not centred")
    assert(panel.x >= 0 and panel.y >= 0, name .. " does not fit the window")
    for i, a in ipairs(panel.children) do
        assert(a.x >= panel.x and a.y >= panel.y and a.x + a.w <= panel.x + panel.w
            and a.y + a.h <= panel.y + panel.h, name .. " has a widget outside its panel")
        for j = i + 1, #panel.children do
            local b = panel.children[j]
            assert(a.x + a.w <= b.x or b.x + b.w <= a.x or a.y + a.h <= b.y or b.y + b.h <= a.y,
                name .. " has overlapping widgets")
        end
    end
end

local function checkFullscreen()
    click("settings")
    checkLayout("settings")
    assert(not stack.top().widgets.fullscreen.value, "the toggle does not show the window mode")
    click("fullscreen")
    assert(love.window.getFullscreen(), "the toggle did not enter full screen")
    assert(require("config").read().fullscreen, "full screen was not remembered")
    love.event.pump()
    checkLayout("settings in full screen")
    click("fullscreen")
    assert(not love.window.getFullscreen(), "the toggle did not leave full screen")
    love.event.pump()
    click("back")
end

local function checkLanguages()
    local config, i18n = require("config"), require("i18n")
    click("settings")
    for _, code in ipairs(i18n.languages) do
        click(code)
        checkLayout("settings in " .. code)
        assert(config.read().language == code, code .. " was not remembered")
    end
    i18n.set("en")
    config.apply()
    assert(i18n.current == "fr", "the saved language was not applied")
    click("en")
    click("back")
end

local function create(walls, size, seed)
    click("newWorld")
    click(walls)
    click(size)
    click("seed")
    love.textinput(seed)
    click("create")
    assert(inGame(), "no world was created")
    return stack.top().state
end

local function leave()
    love.keypressed("escape")
    checkLayout("pause")
    click("menu")
    assert(onMenu(), "the pause did not lead to the main menu")
end

local function snapshot(state)
    local result = { state.width, state.height, state.wallCount }
    for _, list in ipairs({ state.food, state.animals }) do
        for _, item in ipairs(list) do
            result[#result + 1] = ("%.6f %.6f"):format(item.x, item.y)
        end
    end
    return table.concat(result, " ")
end

local function checkWorlds()
    for _, case in ipairs({ { "empty", "small" }, { "random", "medium" }, { "rooms", "large" } }) do
        local walls, size = case[1], case[2]
        local state = create(walls, size, "41")
        assert(state.width == params.sizes[size].width, "wrong size of the " .. walls .. " world")
        assert((state.wallCount > 0) == (walls ~= "empty"), "wrong walls in the " .. walls .. " world")
        assert(#state.animals == params.species.herbivore.start + params.species.predator.start,
            "wrong starting animals")
        local first = snapshot(state)
        run(0.2)
        assert(state.steps > 0, "the created world stands still")
        love.draw()
        leave()
        assert(snapshot(create(walls, size, "41")) == first, "the same seed gave another world")
        leave()
        assert(snapshot(create(walls, size, "42")) ~= first, "another seed gave the same world")
        leave()
    end
end

local function checkForm()
    click("newWorld")
    local form = stack.top().widgets
    assert(form.empty.selected and form.medium.selected, "the default is not the standard world")
    assert(form.food.value == params.food.start
        and form.herbivores.value == params.species.herbivore.start
        and form.predators.value == params.species.predator.start, "the default counts are not standard")

    click("seed")
    love.textinput("x")
    love.textinput("1234567890")
    assert(form.seed.value == "123456789", "the seed field did not take nine digits")
    love.keypressed("backspace")
    assert(form.seed.value == "12345678", "backspace did not delete a digit")
    click("reseed")
    assert(form.seed.value:match("^%d+$"), "no new seed")

    for _, name in ipairs({ "food", "herbivores", "predators" }) do
        local slider = form[name]
        love.mousepressed(slider.x, slider.y + slider.h - 11, 1)
        love.mousereleased(slider.x, slider.y + slider.h - 11, 1)
        assert(slider.value == 0, "the slider of " .. name .. " did not reach zero")
    end
    click("seed")
    love.keypressed("backspace")
    click("create")
    local state = stack.top().state
    assert(#state.food == 0 and #state.animals == 0, "zero counts were not used")
    leave()

    click("newWorld")
    love.keypressed("escape")
    assert(onMenu(), "Esc did not close the new world screen")
    click("newWorld")
    click("back")
    love.keypressed("escape")
    assert(onMenu(), "Esc left the main menu")
end

return function()
    menu.open()
    assert(onMenu(), "the game does not start at the main menu")

    local mainMenu = stack.pop()
    local backdrop = stack.top()
    stack.push(mainMenu)
    click("newWorld")
    checkLayout("new world")
    local steps = backdrop.state.steps
    run(0.5)
    assert(backdrop.state.steps > steps, "the background stands still")
    click("back")

    checkForm()
    checkWorlds()
    checkFullscreen()
    checkLanguages()

    create("empty", "medium", "7")
    love.keypressed("escape")
    checkFullscreen()
    click("resume")
    assert(inGame(), "resume did not return to the game")

    local width, height = love.graphics.getDimensions()
    love.window.updateMode(MIN_W, MIN_H)
    love.event.pump()
    love.draw()
    local toolbar = stack.top().toolbar.panel
    assert(toolbar.x >= 0 and toolbar.x + toolbar.w <= MIN_W and toolbar.y + toolbar.h <= MIN_H,
        "the toolbar does not fit the smallest window")
    love.keypressed("escape")
    checkLayout("pause, resized")
    click("settings")
    checkLayout("settings, resized")
    click("back")
    click("menu")
    checkLayout("menu, resized")
    click("newWorld")
    checkLayout("new world, resized")
    click("back")
    love.window.updateMode(width, height)
    love.event.pump()
    checkLayout("menu, restored")

    local drawn = 0
    local top = stack.top()
    local original = top.draw
    top.draw = function(...)
        original(...)
        drawn = drawn + 1
    end
    return function()
        assert(onMenu() and drawn > 0, "the menu was not drawn at the end")
    end
end
