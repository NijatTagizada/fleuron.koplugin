-- Usage: cd into the plugin dir, then `lua tests/_test_preset_cards.lua`.
local OFF_PROFILE_ID = require("fleuron/core/profile_resolver").OFF_PROFILE_ID
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["fleuron/core/custom_ornament_folder"] = {
    CORNERS = { findImagePath = function() return nil end },
}
package.loaded["fleuron/core/builtin_profiles"] = { PROFILES = {} }
package.loaded["fleuron/core/ornament_catalog"] = {
    findImagePath = function(ornament_id)
        if ornament_id == "known" or ornament_id == "known_tail" then
            return "ornaments/" .. ornament_id .. ".png"
        end
        return nil
    end,
}
local PresetCards = dofile("fleuron/screens/preset_cards.lua")

local passed_count, failed_count = 0, 0
local function runTest(test_name, test_body)
    local succeeded, error_message = pcall(test_body)
    if succeeded then
        passed_count = passed_count + 1
    else
        failed_count = failed_count + 1
        io.stderr:write("FAIL  " .. test_name .. "\n  " .. tostring(error_message) .. "\n")
    end
end
local function assertEqual(actual_value, expected_value, context)
    if actual_value ~= expected_value then
        error((context or "")
            .. " expected=" .. string.format("%q", tostring(expected_value))
            .. " got=" .. string.format("%q", tostring(actual_value)), 2)
    end
end

local CLASSIC = { id = "classic", name = "Classic", headpiece = { ornament_id = "known" } }
local MODERN = { id = "modern", name = "Modern", headpiece = { ornament_id = "missing" } }
local BARE = { id = "bare", name = "Bare" }
local TAIL_ONLY = { id = "tail_only", name = "Tail only", tailpiece = { ornament_id = "known_tail" } }
local PROFILES = { CLASSIC, MODERN, BARE, TAIL_ONLY }

local function ignoreChoice() end

runTest("Off comes first, then the profiles in order", function()
    local cards = PresetCards.buildCards(PROFILES, CLASSIC.id, ignoreChoice)
    assertEqual(#cards, 5)
    assertEqual(cards[1].label, "Off")
    assertEqual(cards[2].label, "Classic")
    assertEqual(cards[4].label, "Bare")
end)

runTest("each card shows its headpiece; Off, a missing image or no ornament shows none", function()
    local cards = PresetCards.buildCards(PROFILES, CLASSIC.id, ignoreChoice)
    assertEqual(cards[1].image_path, nil)
    assertEqual(cards[2].image_path, "ornaments/known.png")
    assertEqual(cards[3].image_path, nil)
    assertEqual(cards[4].image_path, nil)
end)

runTest("a profile without a headpiece shows its tailpiece", function()
    local cards = PresetCards.buildCards(PROFILES, CLASSIC.id, ignoreChoice)
    assertEqual(cards[5].image_path, "ornaments/known_tail.png")
end)

runTest("a profile hands over its page frame at the card size; one without has none", function()
    local framed = { id = "framed", name = "Framed", frame = { frame_id = "rf_19", size_percent = 1000 } }
    local cards = PresetCards.buildCards({ framed, CLASSIC }, framed.id, ignoreChoice)
    assertEqual(cards[1].frame_settings, nil)
    assertEqual(cards[2].frame_settings.frame_id, "rf_19")
    assertEqual(cards[2].frame_settings.size_percent, 300)
    assertEqual(cards[3].frame_settings, nil)
    local broken = { id = "broken", name = "Broken", frame = { frame_id = "unknown" } }
    assertEqual(PresetCards.buildCards({ broken }, nil, ignoreChoice)[2].frame_settings, nil)
end)

runTest("a profile hands over its corners at the card size, keeping their flips", function()
    local cornered = { id = "cornered", name = "Cornered", corners = {
        top_left = { corner_id = "rc_01", size_percent = 10 },
        bottom_right = { corner_id = "rc_01", is_flipped_vertically = true },
    } }
    local cards = PresetCards.buildCards({ cornered, CLASSIC }, cornered.id, ignoreChoice)
    assertEqual(cards[1].corners_settings, nil)
    assertEqual(cards[2].corners_settings.top_left.size_percent, 45)
    assertEqual(cards[2].corners_settings.bottom_right.size_percent, 45)
    assertEqual(cards[2].corners_settings.bottom_right.is_flipped_vertically, true)
    assertEqual(cards[2].corners_settings.top_right, nil)
    assertEqual(cards[3].corners_settings, nil)
end)

runTest("only the selected profile's card is selected, also Off", function()
    local cards = PresetCards.buildCards(PROFILES, MODERN.id, ignoreChoice)
    assertEqual(cards[1].is_selected, false)
    assertEqual(cards[3].is_selected, true)
    assertEqual(cards[2].is_selected, false)
    cards = PresetCards.buildCards(PROFILES, OFF_PROFILE_ID, ignoreChoice)
    assertEqual(cards[1].is_selected, true)
    assertEqual(cards[2].is_selected, false)
end)

runTest("a tap hands over the card's profile, nil for Off", function()
    local chosen_profiles = {}
    local cards = PresetCards.buildCards(PROFILES, CLASSIC.id, function(profile)
        table.insert(chosen_profiles, profile or OFF_PROFILE_ID)
    end)
    cards[3].callback()
    cards[1].callback()
    assertEqual(chosen_profiles[1], MODERN)
    assertEqual(chosen_profiles[2], OFF_PROFILE_ID)
end)

runTest("holding a card passes its profile, nil for Off", function()
    local held_profiles = {}
    local cards = PresetCards.buildCards(PROFILES, CLASSIC.id, ignoreChoice,
        function(profile) table.insert(held_profiles, profile or OFF_PROFILE_ID) end)
    cards[1].hold_callback()
    cards[2].hold_callback()
    assertEqual(held_profiles[1], OFF_PROFILE_ID)
    assertEqual(held_profiles[2], PROFILES[1])
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
