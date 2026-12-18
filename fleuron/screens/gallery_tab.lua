-- The Gallery tab: pick the ornament for the headpiece or the tailpiece from all ornaments, with a preview of that
-- ornament's place. A tap on the chosen ornament takes it out of the role. A tap changes only the draft and this
-- tab; browsing never re-renders the book. Without the preview the cards are taller.
local GalleryCards = require("fleuron/screens/gallery_cards")
local OrnamentCatalog = require("fleuron/core/ornament_catalog")
local OrnamentRole = require("fleuron/core/ornament_role")
local UiMetrics = require("fleuron/screens/ui_metrics")
local PreviewGridTab = require("fleuron/widgets/preview_grid_tab")

local GalleryTab = PreviewGridTab:extend{
    minimum_column_width = UiMetrics.MINIMUM_TILE_WIDTH,
    focus_role = OrnamentRole.HEADPIECE,
}

function GalleryTab:init()
    if not self.is_preview_shown then
        self.row_height = UiMetrics.LARGE_TILE_HEIGHT
    end
    PreviewGridTab.init(self)
end

function GalleryTab:buildItems()
    local role_ornament = self.draft:getOrnamentSettings()[self.focus_role]
    return GalleryCards.buildCards(OrnamentCatalog.listOrnamentIds(), role_ornament and role_ornament.ornament_id,
        function(ornament_id) self:toggleOrnament(ornament_id) end)
end

function GalleryTab:toggleOrnament(ornament_id)
    self.draft:toggleOrnament(self.focus_role, ornament_id)
    self:redraw()
end

return GalleryTab
