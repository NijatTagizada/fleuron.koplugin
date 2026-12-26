-- The button on a gallery's page buttons line that shows the chosen category; a tap lists the categories to choose
-- from. categories: a module with listCategories(), as OrnamentCategories.
local UIManager = require("ui/uimanager")
local GalleryCategory = require("fleuron/core/gallery_category")
local LayoutMath = require("fleuron/core/layout_math")
local UiMetrics = require("fleuron/screens/ui_metrics")
local FramedButton = require("fleuron/widgets/framed_button")
local PopupDialog = require("fleuron/widgets/popup_dialog")
local _ = require("fleuron_i18n").gettext

local CategoryButton = FramedButton:extend{
    line_width = nil,
    categories = nil,
    category_id = nil,
    on_choose = nil,
    text_font_bold = true,
}

-- The button takes one of these parts of the line, the page buttons the others.
local LINE_PART_COUNT = 3
local COLUMN_COUNT = 2
local DROPDOWN_MARK = " ▾"
local CHECK_MARK = "✓ "

function CategoryButton:init()
    self.text = GalleryCategory.findText(self.category_id) .. DROPDOWN_MARK
    self.width = LayoutMath.splitWidth(self.line_width, LINE_PART_COUNT, UiMetrics.GAP)[1]
    self.callback = function() self:showDialog() end
    FramedButton.init(self)
end

-- The categories in rows of COLUMN_COUNT, so the list fits a landscape screen too.
function CategoryButton:showDialog()
    local button_rows = {}
    for category_index, category in ipairs(self.categories.listCategories()) do
        if (category_index - 1) % COLUMN_COUNT == 0 then
            table.insert(button_rows, {})
        end
        table.insert(button_rows[#button_rows], {
            text = (category.id == self.category_id and CHECK_MARK or "") .. category.text,
            callback = function() self.on_choose(category.id) end,
        })
    end
    UIManager:show(PopupDialog:new{ title = _("Category"), button_rows = button_rows })
end

return CategoryButton
