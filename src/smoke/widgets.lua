local i18n = require("i18n")
local stack = require("screens.stack")
local theme = require("ui.theme")
local widgets = require("ui.widgets")

local GLYPHS = { "Ґ", "ґ", "Є", "є", "І", "і", "Ї", "ї", "ñ", "í", "¿", "é", "è", "ê", "Â" }

local function checkGlyphs()
    for _, weight in ipairs({ "regular", "bold" }) do
        local font = theme.font(weight, 18)
        for _, glyph in ipairs(GLYPHS) do
            assert(font:hasGlyphs(glyph), weight .. " font lacks " .. glyph)
        end
    end
end

local function checkTranslation()
    assert(i18n.t("app.title") == "MicroWorld", "known key was not translated")
    assert(not pcall(i18n.t, "no.such.key"), "unknown key was not an error")
end

local function click(x, y, releaseX, releaseY)
    love.mousepressed(x, y, 1)
    love.mousereleased(releaseX or x, releaseY or y, 1)
end

return function()
    checkGlyphs()
    checkTranslation()

    local clicks = 0
    local button = widgets.button({
        x = 480, y = 240, w = 320, h = 52, key = "menu.new_world",
        onClick = function() clicks = clicks + 1 end,
    })
    local toggle = widgets.toggle({
        x = 480, y = 320, w = 320, h = 40, key = "settings.fullscreen", value = false,
    })
    local slider = widgets.slider({
        x = 480, y = 390, w = 320, h = 56, key = "tools.food_growth", min = 0, max = 2, value = 1,
    })
    local panel = widgets.panel({
        x = 440, y = 160, w = 400, h = 320, key = "app.title",
        children = { button, toggle, slider },
    })
    local draws = 0
    local states = { {}, { hovered = true }, { hovered = true, pressed = true } }
    stack.push({
        draw = function()
            local state = states[draws % #states + 1]
            for _, child in ipairs(panel.children) do
                child.hovered, child.pressed = state.hovered, state.pressed
            end
            toggle.value = draws % 2 == 0
            panel:draw()
            draws = draws + 1
        end,
        mousemoved = function(_, ...) panel:mousemoved(...) end,
        mousepressed = function(_, ...) panel:mousepressed(...) end,
        mousereleased = function(_, ...) panel:mousereleased(...) end,
    })

    click(500, 260)
    assert(clicks == 1, "button did not fire")
    click(500, 260, 100, 100)
    click(100, 100, 500, 260)
    assert(clicks == 1, "button fired on a click that left or entered it")

    click(780, 340)
    assert(toggle.value, "toggle did not switch on")
    click(780, 340)
    assert(not toggle.value, "toggle did not switch off")

    love.mousepressed(640, 430, 1)
    assert(math.abs(slider.value - 1) < 0.01, "slider did not jump to the pointer")
    love.mousemoved(2000, 0)
    assert(slider.value == slider.max, "slider did not clamp to max")
    love.mousemoved(-2000, 0)
    assert(slider.value == slider.min, "slider did not clamp to min")
    love.mousereleased(-2000, 0, 1)
    love.mousemoved(640, 430)
    assert(slider.value == slider.min, "slider moved after release")

    click(780, 340)
    slider:mousepressed(700, 430, 1)
    slider:mousereleased(700, 430, 1)

    return function()
        assert(draws >= 6, "not every widget state was drawn")
    end
end
