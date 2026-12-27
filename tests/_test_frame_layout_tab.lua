-- Usage: cd into the plugin dir, then `lua tests/_test_frame_layout_tab.lua`.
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
function SettingsRowsTab:buildMarginRow(label, margin_percent, on_change)
    return { label = label, value = margin_percent, on_change = on_change }
end
function SettingsRowsTab:changeDraft(setValue, ...) setValue(self.draft, ...) end
package.loaded["fleuron/widgets/settings_rows_tab"] = SettingsRowsTab
package.loaded["fleuron/screens/frame_choice_label"] = {}
package.loaded["libs/libkoreader-lfs"] = {}
package.loaded["ffi/sha2"] = {}
package.loaded["fleuron/core/ornament_catalog"] = {}
local ProfileDraft = require("fleuron/core/profile_draft")
local FrameLayoutTab = dofile("fleuron/screens/frame_layout_tab.lua")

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

local function buildTab(frame)
    return FrameLayoutTab:new{ draft = ProfileDraft.new({ id = "custom_1", frame = frame }) }
end

runTest("without a frame there is the scope and a hint", function()
    local rows = buildTab(nil):buildRows()
    assertEqual(#rows, 2)
    assertEqual(rows[1], "scope row")
    assertEqual(rows[2].hint, "No frame: choose one in Gallery.")
end)

runTest("with a frame the scope, size and four margins stand in order with their values", function()
    local rows = buildTab({
        frame_id = "rf_19",
        size_percent = 80,
        margin_percents = { left = 1, top = 2, right = 3, bottom = 4 },
    }):buildRows()
    local labels_and_values = {}
    for row_index = 2, #rows do
        table.insert(labels_and_values, rows[row_index].label .. " " .. rows[row_index].value)
    end
    assertEqual(table.concat(labels_and_values, ", "),
        "Size 80, Space above 2, Space below 4, Space left 1, Space right 3")
end)

runTest("each row changes its own value", function()
    local tab = buildTab({ frame_id = "rf_19" })
    local rows = tab:buildRows()
    rows[2].on_change(65)
    for row_index = 3, 6 do
        rows[row_index].on_change(row_index)
    end
    local frame = tab.draft:getOrnamentSettings().frame
    assertEqual(frame.size_percent, 65)
    assertEqual(frame.margin_percents.top, 3)
    assertEqual(frame.margin_percents.bottom, 4)
    assertEqual(frame.margin_percents.left, 5)
    assertEqual(frame.margin_percents.right, 6)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
