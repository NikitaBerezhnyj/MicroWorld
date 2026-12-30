local colonies = require("sim.colonies")
local i18n = require("i18n")
local params = require("sim.params")
local theme = require("ui.theme")
local widgets = require("ui.widgets")

local floor = math.floor
local colors = theme.colors

local WIDTH, MARGIN, PADDING, ROW = 300, 10, 14, 20
-- columns of the gene table: the name, the animal itself, then its ancestors
local NAME_W, VALUE_W = 92, 45

local Inspector = {}
Inspector.__index = Inspector

local function write(text, x, y, width, align, weight, size)
    widgets.write(text, weight or "regular", size or 14, colors.text, x, y + ROW / 2, width, align or "left")
end

local function geneText(name, value)
    if name == "stickiness" then return ("%.2f"):format(value) end
    if name == "size" then return ("%.1f"):format(value) end
    return ("%d"):format(floor(value + 0.5))
end

function Inspector:layout()
    local animal = self.animal
    self.x, self.y = MARGIN, MARGIN
    -- title, three facts, two table headers and the genes
    self.h = PADDING * 2 + ROW * (6 + #params.species[animal.species].genes) + 8 + 50
    local button = self.button
    button.x, button.y = self.x + PADDING, self.y + self.h - PADDING - button.h
end

-- shows the animal; nil hides the panel
function Inspector:show(animal)
    self.animal = animal
    self:release()
    if animal then self:layout() end
end

function Inspector:contains(x, y)
    if not self.animal then return false end
    self:layout()
    return x >= self.x and x < self.x + self.w and y >= self.y and y < self.y + self.h
end

for _, event in ipairs({ "mousemoved", "mousepressed", "mousereleased" }) do
    Inspector[event] = function(self, ...)
        if not self.animal then return end
        self:layout()
        self.button[event](self.button, ...)
    end
end

-- forgets a press whose release will never arrive
function Inspector:release()
    self.button.pressed, self.button.hovered = false, false
end

function Inspector:draw(following)
    local animal = self.animal
    if not animal then return end
    self:layout()
    widgets.cell(self.x, self.y, self.w, self.h, 20, colors.panel, colors.membrane, 4)

    local x, y, width = self.x + PADDING, self.y + PADDING, WIDTH - 2 * PADDING
    love.graphics.setColor(colors[animal.species])
    love.graphics.circle("fill", x + 7, y + ROW / 2, 7)
    write(i18n.t("species." .. animal.species), x + 22, y, width, "left", "bold", 20)
    y = y + ROW + 4

    local cells = #colonies.members(animal)
    for _, fact in ipairs({
        { "inspect.age", i18n.t("inspect.seconds", floor(animal.age), floor(animal.lifespan)) },
        { "inspect.energy", i18n.t("inspect.of", floor(animal.energy), params.species[animal.species].full) },
        { "inspect.colony", cells > 1 and i18n.t("inspect.cells", cells) or i18n.t("inspect.alone") },
    }) do
        write(i18n.t(fact[1]), x, y, width)
        write(fact[2], x, y, width, "right", "bold")
        y = y + ROW
    end
    y = y + 4

    local column = x + NAME_W
    write(i18n.t("inspect.now"), column, y, VALUE_W, "right", "bold", 12)
    write(i18n.t("inspect.ancestors"), column + VALUE_W, y, width - NAME_W - VALUE_W, "right", "regular", 12)
    y = y + ROW
    for i = 1, params.ancestors do
        write(i18n.t("inspect.back", i), column + VALUE_W * i, y, VALUE_W, "right", "regular", 12)
    end
    y = y + ROW
    for _, name in ipairs(params.species[animal.species].genes) do
        write(i18n.t("gene." .. name), x, y, NAME_W)
        write(geneText(name, animal.genes[name]), column, y, VALUE_W, "right", "bold")
        for i = 1, params.ancestors do
            local genes = animal.ancestors[i]
            local text = genes and geneText(name, genes[name]) or i18n.t("inspect.unknown")
            write(text, column + VALUE_W * i, y, VALUE_W, "right")
        end
        y = y + ROW
    end

    self.button.selected = following
    self.button:draw()
end

local inspector = {}

function inspector.new(onFollow)
    local button = widgets.button({
        x = 0, y = 0, w = WIDTH - 2 * PADDING, h = 40, key = "inspect.follow", onClick = onFollow,
    })
    return setmetatable({ button = button, x = 0, y = 0, w = WIDTH, h = 0 }, Inspector)
end

return inspector
