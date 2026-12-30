local i18n = {}

-- a new language is one more file and its code here
i18n.languages = { "en", "uk", "es", "fr" }

local tables = {}
for _, code in ipairs(i18n.languages) do tables[code] = require("i18n." .. code) end

i18n.current = i18n.languages[1]

-- an unknown code leaves the language as it was
function i18n.set(code)
    if tables[code] then i18n.current = code end
end

-- what a language calls itself
function i18n.name(code)
    return tables[code]["language.name"]
end

-- further arguments fill the format placeholders of the text
function i18n.t(key, ...)
    local text = tables[i18n.current][key] or error("unknown translation key: " .. tostring(key), 2)
    if select("#", ...) == 0 then return text end
    return text:format(...)
end

return i18n
