local strings = require("i18n.en")

local i18n = {}

-- further arguments fill the format placeholders of the text
function i18n.t(key, ...)
    local text = strings[key] or error("unknown translation key: " .. tostring(key), 2)
    if select("#", ...) == 0 then return text end
    return text:format(...)
end

return i18n
