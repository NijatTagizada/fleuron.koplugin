-- The Corners window's Gallery tab: pick the ornament of the chosen corner, with a preview of the page. A tap on the
-- corner's own ornament empties it. A tap changes only the draft and this tab.
local CornerCatalog = require("fleuron/core/corner_catalog")
local CornerCategories = require("fleuron/core/corner_categories")
local CornerChoices = require("fleuron/screens/corner_choices")
local GalleryCards = require("fleuron/screens/gallery_cards")
local UiMetrics = require("fleuron/screens/ui_metrics")
local CategoryGridTab = require("fleuron/widgets/category_grid_tab")

local CornerGalleryTab = CategoryGridTab:extend{
    categories = CornerCategories,
    row_height = UiMetrics.LARGE_TILE_HEIGHT,
    buildChoices = CornerChoices.buildChoices,
}

function CornerGalleryTab:buildItems()
    local corners = self.draft:getOrnamentSettings().corners
    local corner = corners and corners[self.focus_role]
    return GalleryCards.buildCards(CornerCatalog, CornerCategories.listCornerIds(self.category_id),
        corner and corner.corner_id,
        function(corner_id) self:toggleCorner(corner_id) end)
end

function CornerGalleryTab:toggleCorner(corner_id)
    self.draft:toggleCorner(self.focus_role, corner_id)
    self:redraw()
end

return CornerGalleryTab
