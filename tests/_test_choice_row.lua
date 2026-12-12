-- Usage: cd into the plugin dir, then `lua tests/_test_choice_row.lua`.
local function stubWidgetClass()
    local widget_class = {}
    function widget_class:extend(fields)
        return setmetatable(fields or {}, { __index = self })
    end
    return widget_class
end
for _index, module_name in ipairs({
    "ui/widget/container/framecontainer", "ui/widget/horizontalgroup", "ui/widget/container/inputcontainer",
    "ui/widget/linewidget", "ui/widget/verticalgroup", "fleuron/widgets/control_button",
    "fleuron/widgets/separator_line",
}) do
    package.loaded[module_name] = stubWidgetClass()
end
package.loaded["ffi/blitbuffer"] = {}
package.loaded["ui/geometry"] = {}
package.loaded["ui/uimanager"] = { setDirty = function() end }
package.loaded["fleuron/core/layout_math"] = {}
package.loaded["fleuron/screens/ui_metrics"] = {}
local ChoiceRow = dofile("fleuron/widgets/choice_row.lua")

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

local VALUES = { "above", "below", "both" }

runTest("the choice index is the value's place in the list", function()
    assertEqual(ChoiceRow.findChoiceIndex(VALUES, "above"), 1)
    assertEqual(ChoiceRow.findChoiceIndex(VALUES, "both"), 3)
end)

runTest("a value missing from the list chooses the first", function()
    assertEqual(ChoiceRow.findChoiceIndex(VALUES, "sideways"), 1)
    assertEqual(ChoiceRow.findChoiceIndex(VALUES, nil), 1)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
