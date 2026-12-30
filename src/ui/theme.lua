local function hex(value)
    local r, g, b = value:match("^#(%x%x)(%x%x)(%x%x)$")
    return { tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255 }
end

local theme = {
    colors = {
        background = hex("#2f4bd0"),
        wall = hex("#17225c"),
        food = hex("#7be08a"),
        herbivore = hex("#ffd23f"),
        predator = hex("#ff5d73"),
        panel = hex("#f4f6ff"),
        text = hex("#17225c"),
        track = hex("#c9d0f2"),
        -- around the world, when the view reaches past its edge
        outside = hex("#101a45"),
        -- darker shades of the species colours for rims, spikes and colony necks
        rim = {
            herbivore = hex("#c98a12"),
            predator = hex("#b8234a"),
        },
    },
    radius = 16,
}

local files = {
    regular = "assets/fonts/MPLUSRounded1c-Regular.ttf",
    bold = "assets/fonts/MPLUSRounded1c-Bold.ttf",
}
local fonts = {}

function theme.font(weight, size)
    local id = weight .. size
    fonts[id] = fonts[id] or love.graphics.newFont(files[weight], size)
    return fonts[id]
end

return theme
