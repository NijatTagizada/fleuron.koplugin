-- Usage: cd into the plugin dir, then `lua tests/_test_tappable_widget.lua`.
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
package.loaded["ui/widget/container/inputcontainer"] = stubWidgetClass()
package.loaded["ui/geometry"] = { new = function(_geometry_class, rectangle) return rectangle end }
package.loaded["ui/gesturerange"] = { new = function(_range_class, options) return options end }
local TappableWidget = dofile("fleuron/widgets/tappable_widget.lua")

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

local function buildWidget(callbacks)
    local widget = TappableWidget:new(callbacks)
    widget:setTapArea(200, 50)
    return widget
end

runTest("the whole area reacts to a tap, wherever the widget is painted", function()
    local tap_count = 0
    local widget = buildWidget{ callback = function() tap_count = tap_count + 1 end }
    local tap_range = widget.ges_events.TapSelect[1]
    assertEqual(tap_range.ges, "tap")
    assertEqual(tap_range.range().w, 200)
    widget.dimen = { x = 30, y = 40, w = 200, h = 50 }
    assertEqual(tap_range.range().x, 30)
    assertEqual(widget:onTapSelect(), true)
    assertEqual(tap_count, 1)
end)

runTest("holding is listened to only with a hold callback", function()
    assertEqual(buildWidget{ callback = function() end }.ges_events.HoldSelect, nil)
    local hold_count = 0
    local widget = buildWidget{ hold_callback = function() hold_count = hold_count + 1 end }
    assertEqual(widget.ges_events.HoldSelect[1].ges, "hold")
    assertEqual(widget:onHoldSelect(), true)
    assertEqual(hold_count, 1)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
