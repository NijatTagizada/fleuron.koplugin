-- The Gallery tab's cards: every ornament in id order, labelled like "VO-06"; the role's current ornament is selected.
local OrnamentCatalog = require("fleuron/core/ornament_catalog")

local GalleryCards = {}

local function formatLabel(ornament_id)
    return (ornament_id:upper():gsub("_", "-"))
end

-- Returns OrnamentGrid items; a tap calls on_choose(ornament_id).
function GalleryCards.buildCards(ornament_ids, selected_ornament_id, on_choose)
    local cards = {}
    for _index, ornament_id in ipairs(ornament_ids) do
        table.insert(cards, {
            image_path = OrnamentCatalog.findPngPath(ornament_id),
            label = formatLabel(ornament_id),
            is_selected = ornament_id == selected_ornament_id,
            callback = function() on_choose(ornament_id) end,
        })
    end
    return cards
end

return GalleryCards
