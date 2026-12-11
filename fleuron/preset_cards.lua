-- The cards of the Presets tab: "Off" first, then every profile in menu order, each showing its headpiece.
local OrnamentCatalog = require("fleuron/ornament_catalog")
local OrnamentRole = require("fleuron/ornament_role")
local ProfileCatalog = require("fleuron/profile_catalog")
local ProfileResolver = require("fleuron/profile_resolver")
local ValueTypes = require("fleuron/value_types")

local PresetCards = {}

local function findHeadpieceImagePath(profile)
    local headpiece = profile and ValueTypes.readTable(profile[OrnamentRole.HEADPIECE])
    return headpiece and OrnamentCatalog.findPngPath(headpiece.ornament_id)
end

local function buildCard(profile, selected_profile_id, on_choose)
    return {
        image_path = findHeadpieceImagePath(profile),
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
