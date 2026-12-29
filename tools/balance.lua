local dir = arg[0]:match("^(.*)[/\\]") or "."
package.path = dir .. "/../src/?.lua;" .. package.path

local params = require("sim.params")
local world = require("sim.world")

local SPECIES = { "food", "herbivore", "predator" }
local USAGE = "usage: luajit tools/balance.lua [--quick] [--seeds 21-40] [--seconds 600]"
-- share of runs that must keep every species: 16 of 20
local PASS_SHARE = 0.8

local function newWorld(seed)
    return world.new({
        seed = seed,
        herbivores = params.species.herbivore.start,
        predators = params.species.predator.start,
    })
end

local function count(state)
    local result = { food = #state.food, herbivore = 0, predator = 0 }
    local bonded = 0
    for _, animal in ipairs(state.animals) do
        result[animal.species] = result[animal.species] + 1
        if #animal.bonds > 0 then bonded = bonded + 1 end
    end
    return result, bonded
end

local function meanGenes(state, species)
    local names, sums, total = params.species[species].genes, {}, 0
    for _, animal in ipairs(state.animals) do
        if animal.species == species then
            total = total + 1
            for _, name in ipairs(names) do
                sums[name] = (sums[name] or 0) + animal.genes[name]
            end
        end
    end
    if total == 0 then return "-" end
    local parts = {}
    for _, name in ipairs(names) do
        parts[#parts + 1] = (name == "stickiness" and "%s %.2f" or "%s %.0f"):format(name, sums[name] / total)
    end
    return table.concat(parts, ", ")
end

local function run(seed, seconds)
    local state = newWorld(seed)
    local perSecond = math.floor(1 / params.step + 0.5)
    local extinct = {}
    local share, samples = 0, 0
    for step = 1, seconds * perSecond do
        world.step(state)
        if step % perSecond == 0 then
            local counts, bonded = count(state)
            for _, species in ipairs(SPECIES) do
                if counts[species] == 0 then extinct[species] = extinct[species] or step / perSecond end
            end
            if #state.animals > 0 then
                share, samples = share + bonded / #state.animals, samples + 1
            end
        end
    end

    local counts = count(state)
    local alive, populations, deaths = true, {}, {}
    for _, species in ipairs(SPECIES) do
        if counts[species] == 0 then alive = false end
        populations[#populations + 1] = ("%s %d"):format(species, counts[species])
        deaths[#deaths + 1] = ("%s %s"):format(species, extinct[species] and extinct[species] .. " s" or "-")
    end
    return alive, table.concat({
        ("seed %d: %s"):format(seed, alive and "all alive" or "extinction"),
        "  count:     " .. table.concat(populations, ", "),
        "  extinct:   " .. table.concat(deaths, ", "),
        "  herbivore: " .. meanGenes(state, "herbivore"),
        "  predator:  " .. meanGenes(state, "predator"),
        ("  colonies:  %.1f%% of animals on average"):format(samples > 0 and 100 * share / samples or 0),
    }, "\n")
end

local function parse(args)
    local options = { first = 1, last = 20, seconds = 600 }
    local i = 1
    while args[i] do
        local name, value = args[i], args[i + 1]
        if name == "--quick" then
            options.quick = true
            i = i + 1
        elseif name == "--seeds" and value then
            local first, last = value:match("^(%d+)%-(%d+)$")
            first = tonumber(first or value:match("^%d+$"))
            last = tonumber(last) or first
            if not first or last < first then return nil end
            options.seeds = { first, last }
            i = i + 2
        elseif name == "--seconds" and value and value:match("^[1-9]%d*$") then
            options.duration = tonumber(value)
            i = i + 2
        else
            return nil
        end
    end
    if options.quick then options.last, options.seconds = 2, 60 end
    if options.seeds then options.first, options.last = options.seeds[1], options.seeds[2] end
    options.seconds = options.duration or options.seconds
    return options
end

-- starts the workers all at once; reading then waits for each in seed order
local function start(options)
    local interpreter, first = arg[-1], -1
    while arg[first - 1] do first = first - 1 end
    interpreter = arg[first] or interpreter
    local pipes = {}
    for seed = options.first, options.last do
        local command = ('"%s" "%s" --worker %d %d'):format(interpreter, arg[0], seed, options.seconds)
        -- cmd.exe strips the outer pair of quotes
        if package.config:sub(1, 1) == "\\" then command = '"' .. command .. '"' end
        pipes[#pipes + 1] = { seed = seed, output = assert(io.popen(command)) }
    end
    return pipes
end

if arg[1] == "--worker" then
    local alive, report = run(tonumber(arg[2]), tonumber(arg[3]))
    print(report)
    print(alive and "result alive" or "result dead")
    return
end

local options = parse(arg)
if not options then
    io.stderr:write(USAGE, "\n")
    os.exit(1)
end

local started = os.time()
local passed, failed, total = 0, 0, 0
for _, worker in ipairs(start(options)) do
    local report, result = worker.output:read("*a"):match("^(.-)\nresult (%a+)\n$")
    worker.output:close()
    total = total + 1
    if report then
        print(report)
        io.stdout:flush()
        if result == "alive" then passed = passed + 1 end
    else
        failed = failed + 1
        io.stderr:write(("seed %d: the run failed\n"):format(worker.seed))
    end
end

local needed = math.ceil(total * PASS_SHARE)
print(("all species alive in %d of %d runs (%d needed), %d s, %.0f s wall time"):format(
    passed, total, needed, options.seconds, os.difftime(os.time(), started)))
os.exit(failed == 0 and (options.quick or passed >= needed) and 0 or 1)
