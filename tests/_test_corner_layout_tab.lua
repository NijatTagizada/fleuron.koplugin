-- Usage: cd into the plugin dir, then `lua tests/_test_corner_layout_tab.lua`.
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
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["fleuron/core/custom_ornament_folder"] = {
    CORNERS = { findImagePath = function() return nil end },
}
-- Rows are the options they are built with.
local SettingsRowsTab = stubWidgetClass()
function SettingsRowsTab:buildScopeRow() return { label = "scope" } end
function SettingsRowsTab:buildChoiceRow(label, choices) return { label = label, choices = choices } end
function SettingsRowsTab:buildHintRow(text) return { label = text } end
function SettingsRowsTab:buildStepperRow(label, stepper_options)
    stepper_options.label = label
    return stepper_options
end
function SettingsRowsTab:buildMarginRow(label, margin_percent, on_change)
    return { label = label, value = margin_percent, on_change = on_change }
end
function SettingsRowsTab:changeDraft(setValue, ...) setValue(self.draft, ...) end
package.loaded["fleuron/widgets/settings_rows_tab"] = SettingsRowsTab
package.loaded["libs/libkoreader-lfs"] = {}
package.loaded["ffi/sha2"] = {}
package.loaded["fleuron/core/ornament_catalog"] = {}
local ProfileDraft = require("fleuron/core/profile_draft")
local CornerLayoutTab = dofile("fleuron/screens/corner_layout_tab.lua")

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

local HINT = "Empty corner: choose an ornament in Gallery."

local function buildTab(corners, focus_role)
    return CornerLayoutTab:new{
        draft = ProfileDraft.new({ id = "custom_1", corners = corners }),
        focus_role = focus_role,
    }
end

local function describeRows(tab)
    local labels = {}
    for _index, row in ipairs(tab:buildRows()) do
        table.insert(labels, row.label .. (row.value and " " .. row.value or ""))
    end
    return table.concat(labels, ", ")
end

runTest("without corners there is the scope and a hint", function()
    assertEqual(describeRows(buildTab(nil, "top_left")), "scope, " .. HINT)
end)

runTest("an empty corner beside a filled one shows the hint too", function()
    assertEqual(describeRows(buildTab({ top_left = { corner_id = "rc_01" } }, "top_right")), "scope, " .. HINT)
end)

runTest("each row changes the chosen corner only", function()
    local tab = buildTab({
        top_left = { corner_id = "rc_01", horizontal_margin_percent = 1 },
        top_right = { corner_id = "rc_01", size_percent = 40, horizontal_margin_percent = 2,
            vertical_margin_percent = 4, is_flipped_vertically = true },
    }, "top_right")
    assertEqual(describeRows(tab), "scope, Flip, Size 40, Space above 4, Space right 2")
    local rows = tab:buildRows()
    local horizontal_choice, vertical_choice = rows[2].choices[1], rows[2].choices[2]
    assertEqual(horizontal_choice.is_selected, false)
    assertEqual(vertical_choice.is_selected, true)
    horizontal_choice.callback()
    vertical_choice.callback()
    rows[3].on_change(55)
    rows[4].on_change(7)
    rows[5].on_change(9)
    local corners = tab.draft:getOrnamentSettings().corners
    assertEqual(corners.top_right.is_flipped_horizontally, true)
    assertEqual(corners.top_right.is_flipped_vertically, false)
    assertEqual(corners.top_right.size_percent, 55)
    assertEqual(corners.top_right.vertical_margin_percent, 7)
    assertEqual(corners.top_right.horizontal_margin_percent, 9)
    assertEqual(corners.top_left.is_flipped_horizontally, false, "other corner:")
    assertEqual(corners.top_left.size_percent, 30, "other corner:")
    assertEqual(corners.top_left.horizontal_margin_percent, 1, "other corner:")
    assertEqual(corners.top_left.vertical_margin_percent, 0, "other corner:")
end)

runTest("the space rows are named after the two edges of the chosen corner", function()
    local corners = {
        top_left = { corner_id = "rc_01" },
        bottom_left = { corner_id = "rc_01" },
        bottom_right = { corner_id = "rc_01" },
    }
    assertEqual(describeRows(buildTab(corners, "top_left")), "scope, Flip, Size 30, Space above 0, Space left 0")
    assertEqual(describeRows(buildTab(corners, "bottom_left")), "scope, Flip, Size 30, Space below 0, Space left 0")
    assertEqual(describeRows(buildTab(corners, "bottom_right")), "scope, Flip, Size 30, Space below 0, Space right 0")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
