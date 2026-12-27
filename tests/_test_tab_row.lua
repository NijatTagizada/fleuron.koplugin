-- Usage: cd into the plugin dir, then `lua tests/_test_tab_row.lua`.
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
    "ui/widget/container/widgetcontainer", "ui/widget/horizontalgroup", "ui/widget/linewidget",
    "ui/widget/verticalgroup", "fleuron/widgets/control_button",
}) do
    package.loaded[module_name] = stubWidgetClass()
end
package.loaded["fleuron/widgets/control_button"].label_widget = { getSize = function() return { w = 80, h = 30 } end }
package.loaded["ffi/blitbuffer"] = {}
package.loaded["ui/geometry"] = { new = function(_geometry_class, rectangle) return rectangle end }
package.loaded["fleuron/screens/ui_metrics"] = {}
local TabRow = dofile("fleuron/widgets/tab_row.lua")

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

local chosen_indexes = {}
local function buildTabRow()
    chosen_indexes = {}
    return TabRow:new{
        width = 600,
        titles = { "Presets", "Gallery", "Layout" },
        selected_index = 1,
        on_choose = function(tab_index) table.insert(chosen_indexes, tab_index) end,
    }
end
local function getTabButton(tab_row, tab_index)
    return tab_row[1][tab_index][1]
end

runTest("only the chosen tab is bold", function()
    local tab_row = buildTabRow()
    assertEqual(#tab_row[1], 3)
    assertEqual(getTabButton(tab_row, 1).text_font_bold, true)
    assertEqual(getTabButton(tab_row, 3).text_font_bold, false)
end)

runTest("a tap on another tab marks it and tells the owner", function()
    local tab_row = buildTabRow()
    getTabButton(tab_row, 3).callback()
    assertEqual(#chosen_indexes, 1)
    assertEqual(chosen_indexes[1], 3)
    assertEqual(getTabButton(tab_row, 1).text_font_bold, false)
    assertEqual(getTabButton(tab_row, 3).text_font_bold, true)
end)

runTest("a tap on the chosen tab does nothing", function()
    getTabButton(buildTabRow(), 1).callback()
    assertEqual(#chosen_indexes, 0)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
