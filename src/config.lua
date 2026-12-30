local i18n = require("i18n")

-- what the player has chosen in the settings, kept between launches
local config = { file = "settings.txt" }

function config.read()
    local result = {}
    local text = love.filesystem.getInfo(config.file) and love.filesystem.read(config.file)
    for key, value in (text or ""):gmatch("(%w+)=(%w+)") do result[key] = value end
    return { fullscreen = result.fullscreen == "true", language = result.language }
end

function config.write()
    love.filesystem.write(config.file,
        ("fullscreen=%s\nlanguage=%s\n"):format(tostring(love.window.getFullscreen()), i18n.current))
end

function config.apply()
    local saved = config.read()
    i18n.set(saved.language)
    if saved.fullscreen then love.window.setFullscreen(true, "desktop") end
end

return config
