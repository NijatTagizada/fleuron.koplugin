-- The cards of the Presets tab: "Off" first, then every profile in menu order, each showing its headpiece, or its
-- tailpiece when it has no headpiece.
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
        local image_path = ornament and OrnamentCatalog.findPngPath(ornament.ornament_id)
        if image_path then
            return image_path
        end
    end
    return nil
end

local function buildCard(profile, selected_profile_id, on_choose)
    return {
        image_path = findCardImagePath(profile),
        label = ProfileCatalog.findDisplayName(profile),
        is_selected = ProfileResolver.findProfileId(profile) == selected_profile_id,
        callback = function() on_choose(profile) end,
    }
end

-- Returns OrnamentGrid items; a tap calls on_choose(profile), with nil for "Off".
function PresetCards.buildCards(ordered_profiles, selected_profile_id, on_choose)
    local cards = { buildCard(nil, selected_profile_id, on_choose) }
    for _index, profile in ipairs(ordered_profiles) do
        table.insert(cards, buildCard(profile, selected_profile_id, on_choose))
    end
    return cards
end

return PresetCards
