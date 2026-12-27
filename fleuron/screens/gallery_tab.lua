-- The Ornaments window's Gallery tab: pick the ornament for the headpiece or the tailpiece, with a preview of the page.
-- A tap on the chosen ornament takes it out of the role. A tap changes only the draft and this tab; browsing never
-- re-renders the book.
local GalleryCards = require("fleuron/screens/gallery_cards")
local OrnamentCatalog = require("fleuron/core/ornament_catalog")
local OrnamentCategories = require("fleuron/core/ornament_categories")
local OrnamentRole = require("fleuron/core/ornament_role")
local CategoryGridTab = require("fleuron/widgets/category_grid_tab")

local GalleryTab = CategoryGridTab:extend{
    categories = OrnamentCategories,
    focus_role = OrnamentRole.HEADPIECE,
}

function GalleryTab:buildItems()
    local role_ornament = self.draft:getOrnamentSettings()[self.focus_role]
    return GalleryCards.buildCards(OrnamentCatalog, OrnamentCategories.listOrnamentIds(self.category_id),
        role_ornament and role_ornament.ornament_id,
        function(ornament_id) self:toggleOrnament(ornament_id) end)
end

function GalleryTab:toggleOrnament(ornament_id)
    self.draft:toggleOrnament(self.focus_role, ornament_id)
    self:redraw()
end

return GalleryTab
