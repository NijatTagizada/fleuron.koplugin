-- Usage: cd into the plugin dir, then `lua tests/_test_paged_grid.lua`.
local function stubWidgetClass()
    local widget_class = {}
    widget_class.__index = widget_class
    function widget_class:extend(fields)
        fields = fields or {}
        fields.__index = fields
        return setmetatable(fields, { __index = self })
    end
    function widget_class:new(options)
        options = options or {}
        options.ges_events = options.ges_events or {}
        setmetatable(options, self)
        if options.init then
            options:init()
        end
        return options
    end
    return widget_class
end
for _index, module_name in ipairs({
    "ui/widget/container/inputcontainer", "ui/widget/horizontalgroup", "ui/widget/horizontalspan",
    "ui/widget/verticalgroup", "ui/widget/verticalspan",
    "fleuron/widgets/page_navigator",
}) do
    package.loaded[module_name] = stubWidgetClass()
end
local is_ui_mirrored = false
package.loaded["ui/bidi"] = {
    flipDirectionIfMirroredUILayout = function(direction)
        if is_ui_mirrored then
            return ({ west = "east", east = "west" })[direction] or direction
        end
        return direction
    end,
}
package.loaded["ui/gesturerange"] = { new = function(_range_class, options) return options end }
package.loaded["fleuron/screens/ui_metrics"] = { TOUCH_TARGET_HEIGHT = 50, GAP = 10 }

local PagedGrid = dofile("fleuron/widgets/paged_grid.lua")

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

-- 2 columns of 100 px rows in 280 px: 2 rows per page next to the navigator, so 10 items make 3 pages.
-- options (optional): heading, is_filling_height, is_opening_on_selected and selected_index.
local function buildGrid(item_count, page_number, options)
    options = options or {}
    local items = {}
    for item_index = 1, item_count do
        items[item_index] = { is_selected = item_index == options.selected_index }
    end
    local changed_pages = {}
    local grid = PagedGrid:new{
        width = 600,
        max_height = 280,
        column_count = 2,
        row_height = 100,
        items = items,
        buildPage = function(_page_items, row_height) return { row_height = row_height } end,
        heading = options.heading,
        is_filling_height = options.is_filling_height,
        is_opening_on_selected = options.is_opening_on_selected,
        page_number = page_number,
        on_page_change = function(target_page) table.insert(changed_pages, target_page) end,
    }
    return grid, changed_pages
end

local function swipe(grid, direction)
    return grid:onSwipe(nil, { direction = direction })
end

runTest("a swipe west shows the next page, east the previous one", function()
    local grid, changed_pages = buildGrid(10, 2)
    assertEqual(swipe(grid, "west"), true)
    assertEqual(swipe(grid, "east"), true)
    assertEqual(changed_pages[1], 3)
    assertEqual(changed_pages[2], 1)
end)

runTest("a swipe past the first or the last page changes nothing", function()
    local first_page_grid, first_page_changes = buildGrid(10, 1)
    assertEqual(swipe(first_page_grid, "east"), true)
    local last_page_grid, last_page_changes = buildGrid(10, 3)
    assertEqual(swipe(last_page_grid, "west"), true)
    assertEqual(#first_page_changes + #last_page_changes, 0)
end)

runTest("an up or down swipe is left to the window", function()
    local grid, changed_pages = buildGrid(10, 2)
    assertEqual(swipe(grid, "north"), false)
    assertEqual(swipe(grid, "south"), false)
    assertEqual(#changed_pages, 0)
end)

runTest("a mirrored right-to-left interface turns the other way", function()
    is_ui_mirrored = true
    local grid, changed_pages = buildGrid(10, 2)
    swipe(grid, "west")
    is_ui_mirrored = false
    assertEqual(changed_pages[1], 1)
end)

runTest("a grid on one page does not listen to swipes", function()
    local grid = buildGrid(4)
    assertEqual(grid.ges_events.Swipe, nil)
    grid = buildGrid(10)
    assertEqual(grid.ges_events.Swipe ~= nil, true)
end)

local function findShownPage(selected_index, page_number, is_opening_on_selected)
    local grid = buildGrid(10, page_number, {
        selected_index = selected_index,
        is_opening_on_selected = is_opening_on_selected,
    })
    return grid.page_number
end

runTest("the page of the selected item is shown without a page number or when asked for", function()
    assertEqual(findShownPage(10, nil), 3)
    assertEqual(findShownPage(10, 2), 2, "page number:")
    assertEqual(findShownPage(10, 2, true), 3, "asked for:")
end)

runTest("without a selected item the given page is kept, within the pages there are", function()
    assertEqual(findShownPage(nil, 2, true), 2)
    assertEqual(findShownPage(nil, nil), 1)
    assertEqual(findShownPage(nil, 9), 3)
end)

local HEADING = { getSize = function() return { w = 200, h = 50 } end }

-- The parts of the grid from top to bottom: the line above the page (nil without one), the page, the empty rows.
local function readParts(grid)
    local parts = grid[1]
    if #parts == 2 then
        return nil, parts[1], parts[2]
    end
    return parts[1], parts[3], parts[4]
end

runTest("without a heading the page buttons stand above the page and only when there are more pages", function()
    local top_line = readParts(buildGrid(10))
    assertEqual(top_line.page_count, 3)
    assertEqual(top_line.width, 600)
    top_line = readParts(buildGrid(4))
    assertEqual(top_line, nil)
end)

runTest("a heading takes its width, the page buttons the rest", function()
    local top_line = readParts(buildGrid(10, 1, { heading = HEADING }))
    assertEqual(top_line[1], HEADING)
    assertEqual(top_line[3].page_count, 3)
    assertEqual(top_line[3].width, 390)
end)

runTest("a heading stays at its place without page buttons when all items fit", function()
    local top_line = readParts(buildGrid(2, 1, { heading = HEADING }))
    assertEqual(top_line[1], HEADING)
    assertEqual(top_line[3].page_count, nil)
    assertEqual(top_line[3].width, 390)
end)

runTest("missing rows are left empty, so the line above never moves", function()
    local _top_line, _page, empty_rows = readParts(buildGrid(10, 1))
    assertEqual(empty_rows.width, 0)
    _top_line, _page, empty_rows = readParts(buildGrid(10, 3))
    assertEqual(empty_rows.width, 110, "last page")
    _top_line, _page, empty_rows = readParts(buildGrid(2, 1, { heading = HEADING }))
    assertEqual(empty_rows.width, 110, "one page with a heading")
end)

runTest("rows filling the height are equally high in a full and in a short list", function()
    local filling_options = { heading = HEADING, is_filling_height = true }
    local _top_line, page = readParts(buildGrid(10, 1, filling_options))
    assertEqual(page.row_height, 105)
    _top_line, page = readParts(buildGrid(2, 1, filling_options))
    assertEqual(page.row_height, 105)
end)

runTest("rows filling the height use the page buttons' line too when there are none", function()
    local _top_line, page = readParts(buildGrid(4, 1, { is_filling_height = true }))
    assertEqual(page.row_height, 135)
    _top_line, page = readParts(buildGrid(10, 1, { is_filling_height = true }))
    assertEqual(page.row_height, 105)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
