-- The Gallery tab: pick the ornament for the headpiece or the tailpiece from all ornaments, with a preview of that
-- ornament's place. A tap changes only the draft and this tab; browsing never re-renders the book.
local GalleryCards = require("fleuron/gallery_cards")
local OrnamentCatalog = require("fleuron/ornament_catalog")
local OrnamentRole = require("fleuron/ornament_role")
local PreviewGridTab = require("fleuron/widgets/preview_grid_tab")

local GalleryTab = PreviewGridTab:extend{
    column_count = 4,
    focus_role = OrnamentRole.HEADPIECE,
}

function GalleryTab:buildItems()
    local role_ornament = self.draft:getOrnamentSettings()[self.focus_role]
    return GalleryCards.buildCards(OrnamentCatalog.listOrnamentIds(), role_ornament and role_ornament.ornament_id,
        function(ornament_id) self:chooseOrnament(ornament_id) end)
end

function GalleryTab:chooseOrnament(ornament_id)
    self.draft:chooseOrnament(self.focus_role, ornament_id)
    self:redraw()
end

return GalleryTab
