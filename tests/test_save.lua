local colonies = require("sim.colonies")
local params = require("sim.params")
local save = require("sim.save")
local world = require("sim.world")

local function run(state, steps)
    for _ = 1, steps do world.step(state) end
end

-- the first difference between two tables, or nil; bonds make them cyclic
local function difference(a, b, path, seen)
    if a == b then return nil end
    if type(a) ~= "table" or type(b) ~= "table" then
        return ("%s: %s ~= %s"):format(path, tostring(a), tostring(b))
    end
    seen[a] = seen[a] or {}
    if seen[a][b] then return nil end
    seen[a][b] = true
    local keys = {}
    for key in pairs(a) do keys[key] = true end
    for key in pairs(b) do keys[key] = true end
    for key in pairs(keys) do
        local found = difference(a[key], b[key], path .. "." .. tostring(key), seen)
        if found then return found end
    end
end

-- a grid may keep a cell that has emptied, which a fresh one never had
local function tidy(state)
    for index, cell in pairs(state.foodGrid.cells) do
        if #cell == 0 then state.foodGrid.cells[index] = nil end
    end
    return state
end

local function same(a, b)
    local found = difference(tidy(a), tidy(b), "world", {})
    assert(not found, found)
end

local function busy()
    local state = world.new({ seed = 11, walls = "rooms", herbivores = 80, predators = 10 })
    world.setFoodGrowth(state, 1.5)
    local largest, digesting = 0, false
    for _ = 1, 3000 do
        world.step(state)
        for _, animal in ipairs(state.animals) do
            largest = math.max(largest, #colonies.members(animal))
            digesting = digesting or animal.digesting ~= nil
        end
        if state.steps >= 300 and largest >= 3 and digesting then break end
    end
    local found = { colony = false, digesting = false, unripe = false, ancestors = false }
    for _, animal in ipairs(state.animals) do
        found.colony = found.colony or #colonies.members(animal) >= 3
        found.digesting = found.digesting or animal.digesting ~= nil
        found.ancestors = found.ancestors or #animal.ancestors > 1
    end
    for _, plant in ipairs(state.food) do found.unripe = found.unripe or plant.unripe ~= nil end
    for name, present in pairs(found) do assert(present, "the world to save has no " .. name) end
    assert(state.wallCount > 0, "the world to save has no walls")
    return state
end

return {
    ["a restored world equals the saved one"] = function()
        local state = busy()
        same(state, assert(save.decode(save.encode(state))))
    end,

    ["a restored world lives on like an uninterrupted one"] = function()
        local state = busy()
        local restored = assert(save.decode(save.encode(state)))
        local steps = state.steps
        run(state, 1000)
        run(restored, 1000)
        assert(restored.steps == steps + 1000 and #restored.animals > 0, "nothing was left to compare")
        same(state, restored)
    end,

    ["a broken text is refused without an error"] = function()
        local text = save.encode(world.new({ seed = 2, herbivores = 5, predators = 1 }))
        local middle = math.floor(#text / 2)
        local flipped = text:sub(middle, middle) == "1" and "2" or "1"
        for name, broken in pairs({
            empty = "",
            garbage = "\0\1\2 not a save",
            header = text:match("^[^\n]*\n"),
            half = text:sub(1, middle),
            short = text:sub(1, -2),
            long = text .. " 1",
            flipped = text:sub(1, middle - 1) .. flipped .. text:sub(middle + 1),
            version = text:gsub("MicroWorld 2", "MicroWorld 3", 1),
        }) do
            assert(save.decode(broken) == nil, "accepted a save that is " .. name)
        end
    end,

    ["the settings make the same world again"] = function()
        local state = world.new({ seed = 4, walls = "random", size = "small", herbivores = 20, predators = 3 })
        local restored = assert(save.decode(save.encode(state)))
        same(world.new(restored.settings), state)
    end,

    ["extinction is remembered from the step it happened"] = function()
        local state = world.new({ seed = 6, herbivores = 3 })
        for _, animal in ipairs(state.animals) do animal.age = animal.lifespan end
        run(state, 1)
        local at, food = state.extinctAt, #state.food
        assert(at == 1, "the extinction was not noticed")
        run(state, 300)
        assert(state.extinctAt == at and #state.food > food, "food stopped or the lifetime moved")
        assert(assert(save.decode(save.encode(state))).extinctAt == at)
        world.addAnimal(state, "herbivore", 100, 100, { size = params.genes.size.min })
        run(state, 1)
        assert(not state.extinctAt, "a new animal did not end the extinction")
    end,

    ["a world that never had animals is not extinct"] = function()
        local state = world.new({ seed = 6 })
        run(state, 10)
        assert(not state.extinctAt)
    end,
}
