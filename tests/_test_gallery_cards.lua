-- Usage: cd into the plugin dir, then `lua tests/_test_gallery_cards.lua`.
local catalog = {
    findImagePath = function(ornament_id) return "ornaments/" .. ornament_id .. ".png" end,
    findDisplayName = function(ornament_id) return "Name of " .. ornament_id end,
}
local GalleryCards = dofile("fleuron/screens/gallery_cards.lua")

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

local ORNAMENT_IDS = { "vd_36", "vo_06", "fs_01" }
local function ignoreChoice() end

runTest("one card per ornament, in the given order, with its name and image", function()
    local cards = GalleryCards.buildCards(catalog, ORNAMENT_IDS, nil, ignoreChoice)
    assertEqual(#cards, 3)
    assertEqual(cards[1].label, "Name of vd_36")
    assertEqual(cards[2].label, "Name of vo_06")
    assertEqual(cards[2].image_path, "ornaments/vo_06.png")
end)

runTest("only the role's ornament is selected; an empty role selects none", function()
    local cards = GalleryCards.buildCards(catalog, ORNAMENT_IDS, "vo_06", ignoreChoice)
    assertEqual(cards[1].is_selected, false)
    assertEqual(cards[2].is_selected, true)
    cards = GalleryCards.buildCards(catalog, ORNAMENT_IDS, nil, ignoreChoice)
    assertEqual(cards[2].is_selected, false)
end)

runTest("a tap hands over the card's ornament id", function()
    local chosen_ornament_id
    local cards = GalleryCards.buildCards(catalog, ORNAMENT_IDS, nil,
        function(ornament_id) chosen_ornament_id = ornament_id end)
    cards[3].callback()
    assertEqual(chosen_ornament_id, "fs_01")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
