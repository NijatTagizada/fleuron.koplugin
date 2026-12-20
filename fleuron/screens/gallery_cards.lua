-- The Gallery tab's cards: one for every given ornament; the role's current ornament is selected.
local OrnamentCatalog = require("fleuron/core/ornament_catalog")

local GalleryCards = {}

-- Returns OrnamentGrid items; a tap calls on_choose(ornament_id).
function GalleryCards.buildCards(ornament_ids, selected_ornament_id, on_choose)
    local cards = {}
    for _index, ornament_id in ipairs(ornament_ids) do
        table.insert(cards, {
            image_path = OrnamentCatalog.findImagePath(ornament_id),
            label = OrnamentCatalog.findDisplayName(ornament_id),
            is_selected = ornament_id == selected_ornament_id,
            callback = function() on_choose(ornament_id) end,
        })
    end
    return cards
end

return GalleryCards
