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

local function describePlaces(image_width, image_height, size_percent, margin_percent, page_width, page_height)
    local descriptions = {}
    for _index, position in ipairs(CornerLayout.POSITIONS) do
        local place = CornerLayout.placeImage(position, image_width, image_height, size_percent, margin_percent,
            page_width, page_height)
        table.insert(descriptions, position.id .. " " .. place.page_x .. "," .. place.page_y .. " "
            .. place.width .. "x" .. place.height)
    end
    return table.concat(descriptions, "; ")
end

runTest("an image touches both edges of its corner", function()
    assertEqual(describePlaces(600, 300, 50, 0, 600, 800),
        "top_left 0,0 300x150; top_right 300,0 300x150; bottom_left 0,650 300x150; bottom_right 300,650 300x150")
end)

runTest("the margin moves every corner inwards, by the page's short side", function()
    assertEqual(describePlaces(300, 600, 50, 10, 800, 600),
        "top_left 60,60 150x300; top_right 590,60 150x300; bottom_left 60,240 150x300; bottom_right 590,240 150x300")
end)

runTest("a small image is enlarged to the wanted size", function()
    assertEqual(describePlaces(100, 100, 50, 0, 600, 800):match("^top_left [%d,]+ (%d+x%d+)"), "300x300")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
