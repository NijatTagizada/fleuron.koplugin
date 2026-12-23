-- The cards of the Presets tab: "Off" first, then every profile in menu order, each showing its headpiece, its
-- tailpiece when it has no headpiece, or its page frame when it has neither.
local FrameCards = require("fleuron/screens/frame_cards")
local FrameLimits = require("fleuron/core/frame_limits")
local OrnamentCatalog = require("fleuron/core/ornament_catalog")
local OrnamentRole = require("fleuron/core/ornament_role")
local ProfileCatalog = require("fleuron/core/profile_catalog")
local ProfileResolver = require("fleuron/core/profile_resolver")
local ValueTypes = require("fleuron/core/value_types")

local PresetCards = {}

-- The image of the profile's first ornament in OrnamentRole.ALL order that has one, or nil.
local function findCardImagePath(profile)
    for _index, role in ipairs(OrnamentRole.ALL) do
        local ornament = profile and ValueTypes.readTable(profile[role])
        local image_path = ornament and OrnamentCatalog.findImagePath(ornament.ornament_id)
        if image_path then
            return image_path
        end
    end
    return nil
end

local function findCardFrameSettings(profile)
    local frame_settings = FrameLimits.clampFrame(profile and profile.frame)
    return frame_settings and FrameCards.buildCardSettings(frame_settings.frame_id)
end

local function buildCard(profile, selected_profile_id, on_choose, on_hold)
    return {
        image_path = findCardImagePath(profile),
        frame_settings = findCardFrameSettings(profile),
        label = ProfileCatalog.findDisplayName(profile),
        is_selected = ProfileResolver.findProfileId(profile) == selected_profile_id,
        callback = function() on_choose(profile) end,
        hold_callback = function() on_hold(profile) end,
    }
end

-- Returns OrnamentGrid items; a tap calls on_choose(profile) and holding calls on_hold(profile), with nil for "Off".
function PresetCards.buildCards(ordered_profiles, selected_profile_id, on_choose, on_hold)
    local cards = { buildCard(nil, selected_profile_id, on_choose, on_hold) }
    for _index, profile in ipairs(ordered_profiles) do
        table.insert(cards, buildCard(profile, selected_profile_id, on_choose, on_hold))
    end
    return cards
end

return PresetCards
