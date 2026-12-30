local animals = require("sim.animals")
local colonies = require("sim.colonies")
local game = require("screens.game")
local params = require("sim.params")
local stack = require("screens.stack")
local world = require("sim.world")

local function add(state, species, x, y, genes)
    return assert(animals.add(state, species, x, y, genes), "no room for a test animal")
end

local function extremes(bound)
    local genes = {}
    for name, limit in pairs(params.genes) do genes[name] = limit[bound] end
    return genes
end

local function kinds(effects)
    local result = {}
    for _, effect in ipairs(effects) do result[effect.kind] = true end
    return result
end

local function run(seconds)
    for _ = 1, math.floor(seconds * 60) do love.update(1 / 60) end
end

return function()
    local state = world.new({ seed = 3, walls = "rooms", herbivores = 80, predators = 10 })
    -- the middle of a chamber
    local x, y = state.width / 2 + 40, state.height / 2 + 160
    local smallest = add(state, "herbivore", x, y, extremes("min"))
    add(state, "herbivore", x + 40, y, extremes("max"))
    add(state, "predator", x, y + 40, extremes("min"))
    add(state, "predator", x + 40, y + 40, extremes("max"))
    colonies.bond(add(state, "herbivore", x - 40, y), add(state, "herbivore", x - 28, y))

    local parent = add(state, "herbivore", x, y - 60)
    parent.age, parent.energy = params.species.herbivore.adultAge, params.species.herbivore.divideAt + 10
    local starved = add(state, "predator", x + 60, y - 60)
    starved.energy = 0.001

    local screen = game.new(state)
    stack.push(screen)

    run(0.1)
    local seen = kinds(screen.scene.effects)
    assert(next(screen.scene.splits), "a division was not shown")
    assert(seen.death, "a starved animal showed no death effect")

    love.keypressed("escape")
    local age = smallest.age
    run(0.5)
    assert(smallest.age == age, "the world ran while paused")
    love.keypressed("escape")
    run(0.1)
    assert(smallest.age > age, "Esc did not resume the world")

    love.keypressed("escape")
    love.draw()
    local width, height = love.graphics.getDimensions()
    local resume = stack.top().widgets.resume
    local resumeX, resumeY = resume.x + resume.w / 2, resume.y + resume.h / 2
    love.mousepressed(resumeX, resumeY, 1)
    love.mousereleased(resumeX, resumeY, 1)
    age = smallest.age
    run(0.1)
    assert(smallest.age > age, "the resume button did not resume the world")

    local view = screen.camera
    local before = view.x
    love.mousepressed(100, 100, 2)
    love.mousemoved(20, 100, -80, 0)
    love.mousereleased(20, 100, 2)
    assert(view.x > before, "dragging did not move the camera")
    before = view.x
    love.mousemoved(100, 100, 80, 0)
    assert(view.x == before, "the camera moved after the drag ended")

    local mouseX, mouseY = love.mouse.getPosition()
    local worldX, worldY = view:toWorld(mouseX, mouseY)
    local zoom = view.zoom
    love.wheelmoved(0, 1)
    assert(view.zoom > zoom, "the wheel did not zoom in")
    local afterX, afterY = view:toWorld(mouseX, mouseY)
    assert(math.abs(afterX - worldX) < 0.01 and math.abs(afterY - worldY) < 0.01,
        "zoom moved the point under the pointer")
    love.wheelmoved(0, -100)
    assert(view.zoom <= math.min(width / state.width, height / state.height) + 1e-9,
        "zooming out stopped before the whole world")
    love.draw()
    love.wheelmoved(0, 100)

    age = smallest.age
    return function()
        assert(smallest.age > age, "the world stood still between frames")
    end
end
