function love.conf(t)
    t.version = "11.5"
    t.identity = "MicroWorld"
    t.window.title = "MicroWorld"
    t.window.icon = "assets/icon.png"
    t.window.width = 1280
    t.window.height = 720
    t.window.resizable = true
    -- the toolbar has to fit
    t.window.minwidth = 1000
    t.window.minheight = 560
    t.window.msaa = 4
end
