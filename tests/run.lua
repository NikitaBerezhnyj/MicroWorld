local dir = arg[0]:match("^(.*)[/\\]") or "."
package.path = dir .. "/../src/?.lua;" .. dir .. "/../src/?/init.lua;" .. package.path

local function testFiles()
    local windows = package.config:sub(1, 1) == "\\"
    local command = windows
        and ('dir /b "%s\\test_*.lua" 2>nul'):format((dir:gsub("/", "\\")))
        or ('ls "%s" | grep "^test_.*\\.lua$"'):format(dir)
    local files = {}
    for name in io.popen(command):lines() do
        files[#files + 1] = dir .. "/" .. name
    end
    table.sort(files)
    return files
end

local passed, failed = 0, 0

local function fail(where, message)
    failed = failed + 1
    io.stderr:write("FAIL ", where, "\n", tostring(message), "\n")
end

local function runFile(path)
    local ok, tests = xpcall(function() return dofile(path) end, debug.traceback)
    if not ok then return fail(path, tests) end

    local names = {}
    for name in pairs(type(tests) == "table" and tests or {}) do
        names[#names + 1] = name
    end
    if #names == 0 then return fail(path, "no tests") end
    table.sort(names)

    for _, name in ipairs(names) do
        local success, err = xpcall(tests[name], debug.traceback)
        if success then
            passed = passed + 1
        else
            fail(path .. ": " .. name, err)
        end
    end
end

local files = arg[1] and { dir .. "/test_" .. arg[1] .. ".lua" } or testFiles()
if #files == 0 then fail(dir, "no test files") end
for _, path in ipairs(files) do
    runFile(path)
end

print(("%d passed, %d failed"):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
