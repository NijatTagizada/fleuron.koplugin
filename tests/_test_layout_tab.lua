-- Usage: cd into the plugin dir, then `lua tests/_test_layout_tab.lua`.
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
function SettingsRowsTab:buildScopeRow() return "scope row" end
function SettingsRowsTab:buildHintRow(text) return { hint = text } end
function SettingsRowsTab:buildStepperRow(label, stepper_options)
    stepper_options.label = label
    return stepper_options
end
function SettingsRowsTab:buildChoiceRow(label, choices) return { label = label, choices = choices } end
function SettingsRowsTab:changeDraft(setValue, ...) setValue(self.draft, ...) end
package.loaded["fleuron/widgets/settings_rows_tab"] = SettingsRowsTab
package.loaded["libs/libkoreader-lfs"] = {}
package.loaded["ffi/sha2"] = {}
package.loaded["fleuron/core/ornament_catalog"] = { findImagePath = function(ornament_id) return ornament_id end }
local ProfileDraft = require("fleuron/core/profile_draft")
local LayoutTab = dofile("fleuron/screens/layout_tab.lua")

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

local HEADPIECE = {
    ornament_id = "vd_36", height_in_em = 3, space_above_in_em = 0.5, space_below_in_em = 0.75, position = "below",
}

local function buildTab(focus_role)
    return LayoutTab:new{ focus_role = focus_role, draft = ProfileDraft.new({ id = "custom_1", headpiece = HEADPIECE }) }
end

runTest("a role without an ornament has the scope and a hint", function()
    local rows = buildTab("tailpiece"):buildRows()
    assertEqual(#rows, 2)
    assertEqual(rows[1], "scope row")
    assertEqual(rows[2].hint, "No tailpiece: choose one in Gallery.")
end)

runTest("the headpiece has the scope, its position and its sizes in order", function()
    local rows = buildTab("headpiece"):buildRows()
    assertEqual(#rows, 5)
    assertEqual(rows[1], "scope row")
    assertEqual(rows[2].label, "Position")
    assertEqual(rows[2].choices[2].title, "Below")
    assertEqual(rows[2].choices[2].is_selected, true)
    local labels_and_values = {}
    for row_index = 3, #rows do
        table.insert(labels_and_values, rows[row_index].label .. " " .. rows[row_index].value)
    end
    assertEqual(table.concat(labels_and_values, ", "), "Size 3, Space above 0.5, Space below 0.75")
end)

runTest("each row changes its own value", function()
    local tab = buildTab("headpiece")
    local rows = tab:buildRows()
    rows[2].choices[3].callback()
    rows[3].on_change(4)
    rows[4].on_change(1)
    rows[5].on_change(2)
    local headpiece = tab.draft:getOrnamentSettings().headpiece
    assertEqual(headpiece.position, "both")
    assertEqual(headpiece.height_in_em, 4)
    assertEqual(headpiece.space_above_in_em, 1)
    assertEqual(headpiece.space_below_in_em, 2)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
