-- Usage: cd into the plugin dir, then `lua tests/_test_framed_button.lua`.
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
local ControlButton = stubWidgetClass()
ControlButton.height = 50
ControlButton.bordersize = 2
function ControlButton:init() self.is_built = true end
package.loaded["fleuron/widgets/control_button"] = ControlButton
package.loaded["fleuron/screens/ui_metrics"] = { BUTTON_RADIUS = 8 }
local FramedButton = dofile("fleuron/widgets/framed_button.lua")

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

runTest("the frame is part of the button's height", function()
    assertEqual(FramedButton:new{}.height, 46)
    assertEqual(FramedButton:new{ height = 40 }.height, 36)
    assertEqual(FramedButton:new{}.is_built, true)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
