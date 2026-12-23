-- The Gallery tab: pick the ornament for the headpiece or the tailpiece, with a preview of the page.
-- A tap on the chosen ornament takes it out of the role. A tap changes only the draft and this tab; browsing never
-- re-renders the book. Without the preview the cards are taller.
-- Only one category of ornaments is shown; the chosen ornament stays chosen when its category is not shown.
local GalleryCards = require("fleuron/screens/gallery_cards")
local OrnamentCategories = require("fleuron/core/ornament_categories")
local OrnamentRole = require("fleuron/core/ornament_role")
local UiMetrics = require("fleuron/screens/ui_metrics")
local CategoryButton = require("fleuron/widgets/category_button")
local PreviewGridTab = require("fleuron/widgets/preview_grid_tab")

local GalleryTab = PreviewGridTab:extend{
    minimum_column_width = UiMetrics.MINIMUM_TILE_WIDTH,
    focus_role = OrnamentRole.HEADPIECE,
    category_id = nil,
    on_category_change = nil,
}

function GalleryTab:init()
    if not self.is_preview_shown then
        self.row_height = UiMetrics.LARGE_TILE_HEIGHT
    end
    PreviewGridTab.init(self)
end

function GalleryTab:buildHeading()
    return CategoryButton:new{
        line_width = self.inner_width,
        categories = OrnamentCategories,
        category_id = self.category_id,
        on_choose = function(category_id) self:chooseCategory(category_id) end,
        show_parent = self.show_parent,
    }
end

function GalleryTab:buildItems()
    local role_ornament = self.draft:getOrnamentSettings()[self.focus_role]
    return GalleryCards.buildCards(OrnamentCategories.listOrnamentIds(self.category_id),
        role_ornament and role_ornament.ornament_id,
        function(ornament_id) self:toggleOrnament(ornament_id) end)
end

function GalleryTab:toggleOrnament(ornament_id)
    self.draft:toggleOrnament(self.focus_role, ornament_id)
    self:redraw()
end

-- Opens on the page with the chosen ornament when the category has it.
function GalleryTab:chooseCategory(category_id)
    self.category_id = category_id
    self.page_number = nil
    self.on_category_change(category_id)
    self:redraw()
end

return GalleryTab
