-- Usage: cd into the plugin dir, then `lua tests/_test_value_stepper.lua`.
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
    "ui/widget/container/widgetcontainer", "ui/widget/horizontalgroup",
    "fleuron/widgets/control_value", "fleuron/widgets/framed_button",
}) do
    package.loaded[module_name] = stubWidgetClass()
end
package.loaded["fleuron/widgets/control_value"].measureTextWidth = function(text) return #text * 10 end
package.loaded["fleuron/screens/ui_metrics"] = { GAP = 10, LAYOUT_ROW_HEIGHT = 40 }
local ValueStepper = dofile("fleuron/widgets/value_stepper.lua")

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

local function clampValue(value)
    return math.max(0, math.min(4, value))
end

local function buildParts(value, on_change)
    return unpack(ValueStepper:new{ value = value, step = 0.25, clampValue = clampValue, on_change = on_change }[1])
end

runTest("a press asks for the value one step further", function()
    local changed_value
    local decrease_button, _value, increase_button = buildParts(1, function(value) changed_value = value end)
    decrease_button.callback()
    assertEqual(changed_value, 0.75)
    increase_button.callback()
    assertEqual(changed_value, 1.25)
end)

runTest("a button is disabled at its limit", function()
    local decrease_button, _value, increase_button = buildParts(0)
    assertEqual(decrease_button.enabled, false)
    assertEqual(increase_button.enabled, true)
    decrease_button, _value, increase_button = buildParts(4)
    assertEqual(decrease_button.enabled, true)
    assertEqual(increase_button.enabled, false)
end)

runTest("the value's width is the same for short and long values", function()
    local _decrease, short_value = buildParts(0)
    local _other_decrease, long_value = buildParts(0.75)
    assertEqual(short_value.text, "0")
    assertEqual(long_value.text, "0.75")
    assertEqual(short_value.width, 70)
    assertEqual(long_value.width, 70)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
