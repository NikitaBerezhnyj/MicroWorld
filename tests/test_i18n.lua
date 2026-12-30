local i18n = require("i18n")

local function shape(text)
    local found = {}
    for spec in text:gmatch("%%[%d]*[ds]") do found[#found + 1] = spec end
    return table.concat(found)
end

return {
    ["every language has the same texts with the same placeholders"] = function()
        local english = require("i18n.en")
        for _, code in ipairs(i18n.languages) do
            local strings = require("i18n." .. code)
            for key, text in pairs(english) do
                assert(strings[key], code .. " lacks " .. key)
                assert(shape(strings[key]) == shape(text), code .. " has other placeholders in " .. key)
            end
            for key in pairs(strings) do assert(english[key], code .. " has the extra " .. key) end
        end
    end,

    ["an unknown language changes nothing"] = function()
        i18n.set("xx")
        assert(i18n.current == "en" and i18n.t("back") == "Back")
    end,
}
