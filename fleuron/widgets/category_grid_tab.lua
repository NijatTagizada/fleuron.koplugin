-- Base of the gallery tabs: PreviewGridTab whose items are the cards of one category, chosen with a button on the page
-- buttons' line. A chosen card stays chosen when its category is not shown. Without the preview the cards are taller.
-- A tab sets categories (see CategoryButton) and defines buildItems() from category_id.
local UiMetrics = require("fleuron/screens/ui_metrics")
local CategoryButton = require("fleuron/widgets/category_button")
local PreviewGridTab = require("fleuron/widgets/preview_grid_tab")

local CategoryGridTab = PreviewGridTab:extend{
    minimum_column_width = UiMetrics.MINIMUM_TILE_WIDTH,
    categories = nil,
    category_id = nil,
    on_category_change = nil,
}

function CategoryGridTab:init()
    if not self.is_preview_shown then
        self.row_height = UiMetrics.LARGE_TILE_HEIGHT
    end
    PreviewGridTab.init(self)
end

function CategoryGridTab:buildHeading()
    return CategoryButton:new{
        line_width = self.inner_width,
        categories = self.categories,
        category_id = self.category_id,
        on_choose = function(category_id) self:chooseCategory(category_id) end,
        show_parent = self.show_parent,
    }
end

-- Opens on the page with the chosen card when the category has it.
function CategoryGridTab:chooseCategory(category_id)
    self.category_id = category_id
    self.page_number = nil
    self.on_category_change(category_id)
    self:redraw()
end

return CategoryGridTab
