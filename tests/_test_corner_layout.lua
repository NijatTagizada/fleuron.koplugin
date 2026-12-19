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

local function describePart(part)
    return table.concat({ part.screen_x, part.screen_y, part.image_x, part.image_y, part.width, part.height }, ",")
end

local function assertParts(corner_parts, expected_parts)
    assertEqual(#corner_parts, #expected_parts)
    for part_index, expected_part in ipairs(expected_parts) do
        assertEqual(describePart(corner_parts[part_index]), expected_part, "part " .. part_index)
    end
end

runTest("each quarter of the image goes to its own corner in portrait", function()
    assertParts(CornerLayout.listCornerParts(600, 800, 300, 200), {
        "0,0,0,0,150,100",
        "450,0,150,0,150,100",
        "0,700,0,100,150,100",
        "450,700,150,100,150,100",
    })
end)

runTest("each quarter of the image goes to its own corner in landscape", function()
    assertParts(CornerLayout.listCornerParts(800, 600, 300, 200), {
        "0,0,0,0,150,100",
        "650,0,150,0,150,100",
        "0,500,0,100,150,100",
        "650,500,150,100,150,100",
    })
end)

runTest("an odd image size leaves out the middle pixel and keeps the outer edges", function()
    assertParts(CornerLayout.listCornerParts(600, 800, 301, 201), {
        "0,0,0,0,150,100",
        "450,0,151,0,150,100",
        "0,700,0,101,150,100",
        "450,700,151,101,150,100",
    })
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
