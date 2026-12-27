-- Usage: cd into the plugin dir, then `lua tests/_test_profiles_tab.lua`.
local OFF_PROFILE_ID = "off"
local MINE = { id = "custom_1", name = "Mine" }
local CLASSIC = { id = "classic", name = "Classic" }
local screen_width, screen_height = 600, 800

package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["device"] = {
    screen = {
        getWidth = function() return screen_width end,
        getHeight = function() return screen_height end,
    },
}
package.loaded["fleuron/core/builtin_profiles"] = { PROFILES = { CLASSIC } }
package.loaded["fleuron/core/profile_draft"] = {
    new = function(profile)
        return { getOrnamentSettings = function() return { source_profile = profile } end }
    end,
}
package.loaded["fleuron/screens/ui_metrics"] = { MINIMUM_PROFILE_CARD_WIDTH = 180, GAP = 10 }
package.loaded["fleuron/widgets/preview_grid_tab"] = {
    extend = function(_tab_class, fields)
        fields.__index = fields
        return fields
    end,
}
local ProfilesTab = dofile("fleuron/screens/profiles_tab.lua")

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

-- A tab with 3 columns of 180 px and these profiles; tab_events lists the chosen and held ones and the redraws.
local function buildTab(source_profile_id)
    local tab_events = {}
    local draft = { source_profile_id = source_profile_id }
    function draft:getSourceProfileId() return self.source_profile_id end
    function draft:chooseProfile(profile) self.source_profile_id = profile and profile.id or OFF_PROFILE_ID end
    local tab = setmetatable({
        inner_width = 560,
        column_count = 3,
        draft = draft,
        ordered_profiles = { MINE, CLASSIC },
        on_profile_hold = function(profile) table.insert(tab_events, "hold " .. (profile and profile.id or "nil")) end,
        redraw = function() table.insert(tab_events, "redraw") end,
    }, ProfilesTab)
    return tab, tab_events
end

runTest("Off comes first, then every profile, each with all of its own ornaments", function()
    local cards = buildTab(MINE.id):buildItems()
    assertEqual(#cards, 3)
    assertEqual(cards[1].label, "Off")
    assertEqual(cards[1].preview_settings.source_profile, nil)
    assertEqual(cards[2].label, "Mine")
    assertEqual(cards[2].preview_settings.source_profile, MINE)
    assertEqual(cards[3].label, "Classic")
end)

runTest("only the draft's profile is selected", function()
    for selected_index, profile_id in ipairs({ OFF_PROFILE_ID, MINE.id, CLASSIC.id }) do
        for card_index, card in ipairs(buildTab(profile_id):buildItems()) do
            assertEqual(card.is_selected, card_index == selected_index, profile_id .. " " .. card_index)
        end
    end
end)

runTest("a tap changes the draft and redraws", function()
    local tab, tab_events = buildTab(MINE.id)
    local cards = tab:buildItems()
    cards[3].callback()
    assertEqual(tab.draft:getSourceProfileId(), CLASSIC.id)
    cards[1].callback()
    assertEqual(tab.draft:getSourceProfileId(), OFF_PROFILE_ID)
    assertEqual(table.concat(tab_events, ", "), "redraw, redraw")
end)

runTest("holding a card reports its profile, nil for Off", function()
    local tab, tab_events = buildTab(MINE.id)
    local cards = tab:buildItems()
    cards[2].hold_callback()
    cards[1].hold_callback()
    assertEqual(table.concat(tab_events, ", "), "hold custom_1, hold nil")
    assertEqual(tab.draft:getSourceProfileId(), MINE.id)
end)

runTest("a card has the screen's shape", function()
    local tab = buildTab(MINE.id)
    tab:buildItems()
    assertEqual(tab.row_height, 240)
    screen_width, screen_height = 800, 600
    tab:buildItems()
    assertEqual(tab.row_height, 135)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
