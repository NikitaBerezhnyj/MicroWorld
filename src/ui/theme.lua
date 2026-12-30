local function hex(value)
    local r, g, b = value:match("^#(%x%x)(%x%x)(%x%x)$")
    return { tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255 }
end

local function style(fill, hover, rim, ink)
    return { fill = hex(fill), hover = hex(hover), rim = hex(rim), ink = hex(ink) }
end

-- the look of a stained slide under a microscope: a pale field and dyed cells
local colors = {
    background = hex("#cdeef2"),
    -- around the world, when the view reaches past its edge
    outside = hex("#8fc4cc"),
    wall = hex("#1d5863"),
    food = hex("#17a673"),
    herbivore = hex("#7b4ee6"),
    predator = hex("#f0386b"),
    -- darker shades of the species colours for rims, spikes and colony necks
    rim = {
        herbivore = hex("#3f1f93"),
        predator = hex("#8f0f3a"),
    },
    panel = hex("#ffffff"),
    membrane = hex("#1d5863"),
    text = hex("#14333f"),
    track = hex("#d5e9ec"),
    accent = hex("#7b4ee6"),
    plot = hex("#e3f3f5"),
    eye = hex("#ffffff"),
    pupil = hex("#14333f"),
    marker = hex("#14333f"),
    -- what is left of an animal that starved or grew old
    dead = hex("#6b8a93"),
    -- over the world behind a dialog
    veil = { 29 / 255, 88 / 255, 99 / 255, 0.35 },
    button = style("#e3f3f5", "#cfe9ec", "#9ccbd2", "#14333f"),
    primary = style("#f0386b", "#f7598a", "#8f0f3a", "#ffffff"),
    selected = style("#7b4ee6", "#8c63ee", "#3f1f93", "#ffffff"),
}

local theme = { colors = colors, radius = 16 }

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
