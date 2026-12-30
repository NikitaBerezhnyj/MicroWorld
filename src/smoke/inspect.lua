local animals = require("sim.animals")
local colonies = require("sim.colonies")
local game = require("screens.game")
local params = require("sim.params")
local stack = require("screens.stack")
local world = require("sim.world")

local state, screen

local function toScreen(x, y)
    local view = screen.camera
    local width, height = love.graphics.getDimensions()
    return (x - view.x) * view.zoom + width / 2, (y - view.y) * view.zoom + height / 2
end

local function click(x, y)
    love.mousepressed(x, y, 1)
    love.mousereleased(x, y, 1)
end

local function clickAnimal(animal)
    click(toScreen(screen.scene:position(animal, screen:alpha())))
end

local function run(seconds)
    for _ = 1, math.floor(seconds * 60 + 0.5) do love.update(1 / 60) end
end

local function add(species, x, y)
    return assert(animals.add(state, species, x, y), "no room for a test animal")
end

local function centred(animal)
    local x, y = toScreen(screen.scene:position(animal, screen:alpha()))
    local width, height = love.graphics.getDimensions()
    return math.abs(x - width / 2) < 2 and math.abs(y - (height - screen.camera.inset) / 2) < 2
end

return function()
    state = world.new({ seed = 8, herbivores = 40, predators = 6 })
    -- in the middle, where the camera is free to centre on them
    local x, y = state.width / 2, state.height / 2
    local prey = add("herbivore", x - 100, y)
    local mate = add("herbivore", x - 90, y)
    colonies.bond(prey, mate)
    prey.ancestors = { mate.genes, prey.genes }

    screen = game.new(state)
    stack.push(screen)
    screen.budget = math.huge
    love.keypressed("space")

    assert(not screen.selected, "something was selected from the start")
    clickAnimal(prey)
    assert(screen.selected == prey, "a click did not select the animal")
    love.draw()
    local panel = screen.inspector
    assert(panel.animal == prey, "the panel does not show the selected animal")

    click(panel.x + 5, panel.y + 5)
    click(screen.graph.x + 5, screen.graph.y + 5)
    assert(screen.selected == prey, "a click on a panel reached the world")
    love.keypressed("3")
    local food = #state.food
    click(panel.x + 5, panel.y + 5)
    click(screen.graph.x + 5, screen.graph.y + 5)
    assert(#state.food == food, "a brush painted through a panel")
    love.keypressed("3")

    local plot = screen.graph
    love.keypressed("g")
    assert(plot.folded, "G did not fold the graph")
    love.draw()
    click(plot.x + plot.w / 2, plot.y + plot.h / 2)
    assert(not plot.folded, "a click did not open the folded graph")
    click(plot.x + plot.w - 10, plot.y + 10)
    assert(plot.folded and screen.selected == prey, "the corner did not fold the graph")
    love.keypressed("g")

    local button = panel.button
    click(button.x + button.w / 2, button.y + button.h / 2)
    assert(screen.following, "the button did not start following")
    love.keypressed("space")
    run(2)
    assert(screen.selected == prey and centred(prey), "the camera did not follow")
    love.mousepressed(600, 300, 2)
    love.mousemoved(550, 300, -50, 0)
    love.mousereleased(550, 300, 2)
    assert(not screen.following, "dragging did not stop following")

    love.keypressed("space")
    click(toScreen(x, y + 300))
    local empty = screen:animalAt(toScreen(x, y + 300))
    assert(screen.selected == empty, "a click elsewhere kept the old selection")

    local doomed = add("predator", x + 100, y)
    clickAnimal(doomed)
    assert(screen.selected == doomed, "the predator was not selected")
    love.draw()
    world.removeAt(state, doomed.x, doomed.y, params.brush.radius)
    run(0.1)
    assert(not screen.selected and not panel.animal, "a removed animal stayed selected")

    screen:setSpeed(16)
    run(3)
    assert(#state.history.samples > 40, "the population was not recorded")

    local shown = add("herbivore", x, y)
    shown.energy = params.species.herbivore.full
    shown.ancestors = { shown.genes }
    love.keypressed("space")
    clickAnimal(shown)
    click(panel.button.x + 20, panel.button.y + 20)

    local drawn = { graph = 0, inspector = 0 }
    for name in pairs(drawn) do
        local widget, draw = screen[name], screen[name].draw
        widget.draw = function(...)
            draw(...)
            drawn[name] = drawn[name] + 1
        end
    end
    return function()
        assert(screen.selected == shown and panel.animal == shown and screen.following,
            "the selection did not last")
        assert(drawn.graph > 0 and drawn.inspector > 0, "the panels were not drawn")
    end
end
