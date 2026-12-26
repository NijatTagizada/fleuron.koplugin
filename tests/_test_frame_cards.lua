-- Usage: cd into the plugin dir, then `lua tests/_test_frame_cards.lua`.
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
local FrameCards = dofile("fleuron/screens/frame_cards.lua")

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

runTest("one card per frame, in the given order, with its name", function()
    local cards = FrameCards.buildCards({ "cf_13", "rf_19" }, "rf_19", function() end)
    assertEqual(#cards, 2)
    assertEqual(cards[1].label, "CF-13")
    assertEqual(cards[1].frame_settings.frame_id, "cf_13")
    assertEqual(cards[1].is_selected, false)
    assertEqual(cards[2].is_selected, true)
end)

runTest("a card shows its frame large and without margins, one with large corners less so", function()
    local bamboo_settings = FrameCards.buildCardSettings("cf_13")
    assertEqual(bamboo_settings.size_percent, 300)
    assertEqual(bamboo_settings.margin_percents.top, 0)
    assertEqual(FrameCards.buildCardSettings("cf_05").size_percent < 300, true)
end)

runTest("a tap hands over the frame's id", function()
    local chosen_ids = {}
    local cards = FrameCards.buildCards({ "cf_13" }, nil, function(frame_id) table.insert(chosen_ids, frame_id) end)
    cards[1].callback()
    assertEqual(chosen_ids[1], "cf_13")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
