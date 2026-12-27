-- Usage: cd into the plugin dir, then `lua tests/_test_settings_rows_tab.lua`.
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
for _index, module_name in ipairs({
    "ui/widget/container/leftcontainer", "ui/widget/textwidget", "ui/widget/verticalgroup", "ui/widget/verticalspan",
    "fleuron/widgets/labeled_row", "fleuron/widgets/preview_grid_tab", "fleuron/widgets/radio_list",
    "fleuron/widgets/value_stepper",
}) do
    package.loaded[module_name] = stubWidgetClass()
end
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
local redraw_count = 0
package.loaded["fleuron/widgets/preview_grid_tab"].redraw = function() redraw_count = redraw_count + 1 end
package.loaded["ui/geometry"] = { new = function(_geometry_class, rectangle) return rectangle end }
package.loaded["fleuron/screens/ui_metrics"] = { GAP = 10, LAYOUT_ROW_HEIGHT = 40 }
local SettingsRowsTab = dofile("fleuron/widgets/settings_rows_tab.lua")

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

local function buildRow(height)
    return { getSize = function() return { w = 580, h = height } end }
end

runTest("the pages are counted with the highest row", function()
    local rows = { buildRow(40), buildRow(65), buildRow(40) }
    local tab = SettingsRowsTab:new{ buildRows = function() return rows end }
    assertEqual(tab:buildItems(), rows)
    assertEqual(tab.row_height, 65)
end)

runTest("a page has gaps between its rows only", function()
    assertEqual(#SettingsRowsTab:new{}:buildPage({ buildRow(40), buildRow(40), buildRow(40) }), 5)
end)

runTest("a margin row keeps its value inside the frame's margin limits", function()
    local changed_value
    local row = SettingsRowsTab:new{}:buildMarginRow("Space left", 4, function(value) changed_value = value end)
    local stepper = row.buildControl()
    assertEqual(row.label, "Space left")
    assertEqual(stepper.value, 4)
    assertEqual(stepper.step, 1)
    assertEqual(stepper.clampValue(50), 10)
    stepper.on_change(5)
    assertEqual(changed_value, 5)
end)

runTest("a change goes to the draft with its arguments and redraws the tab", function()
    local draft = {}
    local tab = SettingsRowsTab:new{ draft = draft }
    tab:changeDraft(function(changed_draft, side, value) changed_draft[side] = value end, "top", 3)
    assertEqual(draft.top, 3)
    assertEqual(redraw_count, 1)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
