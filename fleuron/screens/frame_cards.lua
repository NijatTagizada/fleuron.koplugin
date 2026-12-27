-- The cards of the Frame window's Gallery: one for every given frame, each a small page with that frame. The draft's
-- frame is selected.
local FrameCatalog = require("fleuron/core/frame_catalog")
local FrameLimits = require("fleuron/core/frame_limits")
local ImageName = require("fleuron/core/image_name")
local NineSliceLayout = require("fleuron/core/nine_slice_layout")

local FrameCards = {}

-- Much larger than on the book's page, so the ornaments can be told apart on a card; large corners stop earlier, to
-- keep a gap between them.
local CARD_SIZE_PERCENT = 300
local CARD_CORNER_PART = 0.8

-- The frame's settings for a card, whatever size and margins it has on the page.
function FrameCards.buildCardSettings(frame_id)
    local card_settings = FrameLimits.clampFrame({ frame_id = frame_id })
    card_settings.size_percent = math.min(CARD_SIZE_PERCENT,
        NineSliceLayout.findSizeForCorners(FrameCatalog.findFrame(frame_id), CARD_CORNER_PART))
    return card_settings
end

-- Returns OrnamentGrid items; a tap calls on_choose(frame_id).
function FrameCards.buildCards(frame_ids, selected_frame_id, on_choose)
    local cards = {}
    for _index, frame_id in ipairs(frame_ids) do
        table.insert(cards, {
            frame_settings = FrameCards.buildCardSettings(frame_id),
            label = ImageName.format(frame_id),
            is_selected = frame_id == selected_frame_id,
            callback = function() on_choose(frame_id) end,
        })
    end
    return cards
end

return FrameCards
