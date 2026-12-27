-- Usage: cd into the plugin dir, then `lua tests/_test_layout_math.lua`.
local LayoutMath = dofile("fleuron/core/layout_math.lua")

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

runTest("fitting parts count the gaps between parts only", function()
    assertEqual(LayoutMath.countFittingParts(100, 100, 10), 1)
    assertEqual(LayoutMath.countFittingParts(210, 100, 10), 2)
    assertEqual(LayoutMath.countFittingParts(209, 100, 10), 1)
end)

runTest("at least one part fits, even without room", function()
    assertEqual(LayoutMath.countFittingParts(50, 100, 10), 1)
    assertEqual(LayoutMath.countFittingParts(-30, 100, 10), 1)
end)

runTest("Gallery columns on a 600 px wide screen stay 4 and grow when the screen is wider", function()
    assertEqual(LayoutMath.countFittingParts(580, 130, 10), 4)
    assertEqual(LayoutMath.countFittingParts(780, 130, 10), 5)
end)

local function buildGrid(item_count, height)
    return { item_count = item_count, column_count = 3, height = height, row_height = 100, gap = 10, navigator_height = 60 }
end

runTest("all items are shown when they fit", function()
    assertEqual(LayoutMath.countItemsPerPage(buildGrid(6, 210)), 6)
    assertEqual(LayoutMath.countItemsPerPage(buildGrid(5, 210)), 5)
end)

runTest("items that do not fit are paged in whole rows, leaving room for the navigator", function()
    assertEqual(LayoutMath.countItemsPerPage(buildGrid(9, 300)), 6)
    assertEqual(LayoutMath.countItemsPerPage(buildGrid(9, 250)), 3)
end)

runTest("a page shows at least one row even without room", function()
    assertEqual(LayoutMath.countItemsPerPage(buildGrid(9, 0)), 3)
    assertEqual(LayoutMath.countItemsPerPage(buildGrid(9, -100)), 3)
end)

runTest("stretched rows and the gaps between them fill the height", function()
    assertEqual(LayoutMath.stretchRowHeight(650, 3, 10, 130), 210)
    assertEqual(LayoutMath.stretchRowHeight(651, 3, 10, 130), 210)
    assertEqual(LayoutMath.stretchRowHeight(130, 1, 10, 130), 130)
end)

runTest("stretched rows never get shorter than the minimum", function()
    assertEqual(LayoutMath.stretchRowHeight(100, 1, 10, 130), 130)
    assertEqual(LayoutMath.stretchRowHeight(-50, 1, 10, 130), 130)
end)

runTest("a shape is fitted by the side with less room", function()
    local width, height = LayoutMath.fitShape(600, 800, 300, 200)
    assertEqual(width, 150)
    assertEqual(height, 200)
    width, height = LayoutMath.fitShape(800, 600, 80, 200)
    assertEqual(width, 80)
    assertEqual(height, 60)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
