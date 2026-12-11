-- Usage: cd into the plugin dir, then `lua tests/_test_layout_math.lua`.
local LayoutMath = dofile("fleuron/layout_math.lua")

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

local function sumWidths(widths, gap)
    local total_width = gap * (#widths - 1)
    for _index, width in ipairs(widths) do
        total_width = total_width + width
    end
    return total_width
end

runTest("equal parts without gaps fill the width, the last takes the leftover", function()
    local widths = LayoutMath.splitWidth(1072, 3, 0)
    assertEqual(table.concat(widths, ","), "357,357,358")
    assertEqual(sumWidths(widths, 0), 1072)
end)

runTest("gaps are left between parts and everything still fills the width", function()
    local widths = LayoutMath.splitWidth(1032, 3, 10)
    assertEqual(table.concat(widths, ","), "337,337,338")
    assertEqual(sumWidths(widths, 10), 1032)
end)

runTest("a single part takes the whole width", function()
    assertEqual(table.concat(LayoutMath.splitWidth(500, 1, 10), ","), "500")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
