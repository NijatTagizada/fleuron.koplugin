-- Usage: cd into the plugin dir, then `lua tests/_test_category_grid_tab.lua`.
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
        options.key_events = options.key_events or {}
        setmetatable(options, self)
        if options.init then
            options:init()
        end
        return options
    end
    function widget_class:getSize()
        return { w = 600, h = 50 }
    end
    return widget_class
end
local PreviewGridTab = stubWidgetClass()
PreviewGridTab.is_preview_shown = true
PreviewGridTab.row_height = 100
function PreviewGridTab:init() self.build_count = 1 end
function PreviewGridTab:redraw() self.build_count = self.build_count + 1 end
package.loaded["fleuron/widgets/preview_grid_tab"] = PreviewGridTab
package.loaded["fleuron/widgets/category_button"] = { new = function(_button_class, options) return options end }
package.loaded["fleuron/screens/ui_metrics"] = { MINIMUM_TILE_WIDTH = 130, LARGE_TILE_HEIGHT = 130 }
local CategoryGridTab = dofile("fleuron/widgets/category_grid_tab.lua")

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

runTest("cards are taller without the preview", function()
    assertEqual(CategoryGridTab:new{}.row_height, 100)
    assertEqual(CategoryGridTab:new{ is_preview_shown = false }.row_height, 130)
end)

runTest("choosing a category in the button shows it from its own page", function()
    local chosen_ids = {}
    local tab = CategoryGridTab:new{
        category_id = "all",
        page_number = 4,
        on_category_change = function(category_id) table.insert(chosen_ids, category_id) end,
    }
    local button = tab:buildHeading()
    assertEqual(button.category_id, "all")
    button.on_choose("rustic")
    assertEqual(tab.category_id, "rustic")
    assertEqual(tab.page_number, nil)
    assertEqual(chosen_ids[1], "rustic")
    assertEqual(tab.build_count, 2)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
