-- Usage: cd into the plugin dir, then `lua tests/_test_corner_layout.lua`.
local CornerLayout = dofile("fleuron/core/corner_layout.lua")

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

local function buildSettings(size_percent, horizontal_margin_percent, vertical_margin_percent)
    return {
        size_percent = size_percent,
        horizontal_margin_percent = horizontal_margin_percent,
        vertical_margin_percent = vertical_margin_percent,
    }
end

local function describePlaces(image_width, image_height, corner_settings, page_width, page_height)
    local descriptions = {}
    for _index, position in ipairs(CornerLayout.POSITIONS) do
        local place = CornerLayout.placeImage(position, image_width, image_height, corner_settings, page_width,
            page_height)
        table.insert(descriptions, position.id .. " " .. place.page_x .. "," .. place.page_y .. " "
            .. place.width .. "x" .. place.height)
    end
    return table.concat(descriptions, "; ")
end

runTest("an image touches both edges of its corner", function()
    assertEqual(describePlaces(600, 300, buildSettings(50, 0, 0), 600, 800),
        "top_left 0,0 300x150; top_right 300,0 300x150; bottom_left 0,650 300x150; bottom_right 300,650 300x150")
end)

runTest("each margin moves the corner away from its own edge, by the page's short side", function()
    assertEqual(describePlaces(300, 600, buildSettings(50, 10, 5), 800, 600),
        "top_left 60,30 150x300; top_right 590,30 150x300; bottom_left 60,270 150x300; bottom_right 590,270 150x300")
end)

runTest("a corner is found by its id", function()
    local position = CornerLayout.findPosition("bottom_left")
    assertEqual(position.is_right, false)
    assertEqual(position.is_bottom, true)
    assertEqual(CornerLayout.findPosition("headpiece"), nil)
    assertEqual(CornerLayout.findPosition(nil), nil)
end)

runTest("a small image is enlarged to the wanted size", function()
    assertEqual(describePlaces(100, 100, buildSettings(50, 0, 0), 600, 800):match("^top_left [%d,]+ (%d+x%d+)"), "300x300")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
