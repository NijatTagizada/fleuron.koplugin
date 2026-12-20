-- Usage: cd into the plugin dir, then `lua tests/_test_radio_list.lua`.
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
    "ui/widget/container/widgetcontainer", "ui/widget/horizontalgroup", "ui/widget/horizontalspan",
    "ui/widget/verticalgroup", "fleuron/widgets/radio_button",
}) do
    package.loaded[module_name] = stubWidgetClass()
end
-- A button without a width is 100 px wide.
package.loaded["fleuron/widgets/radio_button"].getSize = function(button) return { w = button.width or 100 } end
package.loaded["ui/widget/horizontalspan"].getSize = function(span) return { w = span.width } end
package.loaded["ui/widget/horizontalgroup"].getSize = function(group)
    local width = 0
    for _index, widget in ipairs(group) do
        width = width + widget:getSize().w
    end
    return { w = width }
end
package.loaded["fleuron/screens/ui_metrics"] = { GAP = 10 }
local RadioList = dofile("fleuron/widgets/radio_list.lua")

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

local function buildButtonGroup(options)
    options.choices = { { title = "Above", is_selected = true }, { title = "Below" } }
    return RadioList:new(options)[1]
end

runTest("stacked choices take the whole width", function()
    local button_group = buildButtonGroup{ width = 301 }
    assertEqual(#button_group, 2)
    assertEqual(button_group[1].width, 301)
    assertEqual(button_group[2].width, 301)
end)

runTest("choices side by side share the width", function()
    local button_group = buildButtonGroup{ width = 301, is_stacked = false }
    assertEqual(button_group[1].width, 150)
    assertEqual(button_group[3].width, 151)
end)

runTest("choices that fit the maximum width keep their own width, with a space between them", function()
    local button_group = buildButtonGroup{ max_width = 220 }
    assertEqual(#button_group, 3)
    assertEqual(button_group[1].width, nil)
    assertEqual(button_group[2].width, 20)
    assertEqual(button_group[3].title, "Below")
end)

runTest("choices too wide for the maximum width share it", function()
    local button_group = buildButtonGroup{ max_width = 219 }
    assertEqual(button_group[1].width, 109)
    assertEqual(button_group[2].width, 0)
    assertEqual(button_group[3].width, 110)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
