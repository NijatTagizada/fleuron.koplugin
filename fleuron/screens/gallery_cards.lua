-- The cards of a gallery of single images: one for every given ornament; the current one is selected.
local GalleryCards = {}

-- catalog: OrnamentCatalog or CornerCatalog. Returns OrnamentGrid items; a tap calls on_choose(ornament_id).
function GalleryCards.buildCards(catalog, ornament_ids, selected_ornament_id, on_choose)
    local cards = {}
    for _index, ornament_id in ipairs(ornament_ids) do
        table.insert(cards, {
            image_path = catalog.findImagePath(ornament_id),
            label = catalog.findDisplayName(ornament_id),
            is_selected = ornament_id == selected_ornament_id,
            callback = function() on_choose(ornament_id) end,
        })
    end
    return cards
end

return GalleryCards
