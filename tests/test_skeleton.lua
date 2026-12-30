local function exitCode(args)
    local windows = package.config:sub(1, 1) == "\\"
    local command = ('"%s" %s >%s 2>&1'):format(arg[-1], args, windows and "nul" or "/dev/null")
    -- cmd.exe strips the outer quotes of a command that starts with one
    local status, _, code = os.execute(windows and '"' .. command .. '"' or command)
    -- LuaJIT built with 5.2 compatibility, as on newer Ubuntu, gives the code as the third result
    if type(status) ~= "number" then return code end
    -- otherwise it is the wait status, outside Windows the exit code is its high byte
    return windows and status or status / 256
end

return {
    ["window is resizable"] = function()
        local previous = love
        love = {}
        dofile("src/conf.lua")
        local t = { window = {} }
        love.conf(t)
        love = previous
        assert(t.window.resizable)
    end,

    ["runner fails on an unknown test name"] = function()
        assert(exitCode("tests/run.lua no_such_test") == 1)
    end,
}
