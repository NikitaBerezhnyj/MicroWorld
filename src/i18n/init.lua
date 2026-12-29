local strings = require("i18n.en")

local i18n = {}

function i18n.t(key)
    return strings[key] or error("unknown translation key: " .. tostring(key), 2)
end

return i18n
