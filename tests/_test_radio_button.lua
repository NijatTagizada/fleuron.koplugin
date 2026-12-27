-- Usage: cd into the plugin dir, then `lua tests/_test_radio_button.lua`.
-- Every stubbed letter is 10 px wide and a text line 30 px high, the radio mark 20 px wide, a touch target 50 px high.
local LETTER_WIDTH, LINE_HEIGHT = 10, 30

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
    "ui/widget/checkmark", "ui/widget/container/inputcontainer", "ui/widget/container/leftcontainer",
    "ui/widget/horizontalgroup", "ui/widget/horizontalspan", "ui/widget/radiomark", "ui/widget/textboxwidget", "ui/widget/textwidget",
    "ui/widget/verticalgroup",
}) do
    package.loaded[module_name] = stubWidgetClass()
end
local function measureMark() return { w = 20, h = LINE_HEIGHT } end
package.loaded["ui/widget/radiomark"].getSize = measureMark
package.loaded["ui/widget/checkmark"].getSize = measureMark
package.loaded["ui/widget/textwidget"].getSize = function(widget)
    return { w = math.min(widget.max_width or math.huge, #widget.text * LETTER_WIDTH), h = LINE_HEIGHT }
end
package.loaded["ui/widget/textboxwidget"].getSize = function(widget)
    return { w = widget.width, h = math.ceil(#widget.text * LETTER_WIDTH / widget.width) * LINE_HEIGHT }
end
package.loaded["ui/widget/horizontalspan"].getSize = function(span) return { w = span.width, h = 0 } end
package.loaded["ui/widget/horizontalgroup"].getSize = function(group)
    local width = 0
    for _index, widget in ipairs(group) do
        width = width + widget:getSize().w
    end
    return { w = width, h = LINE_HEIGHT }
end
package.loaded["ui/widget/verticalgroup"].getSize = function(group)
    local height = 0
    for _index, widget in ipairs(group) do
        height = height + widget:getSize().h
    end
    return { h = height }
end
package.loaded["ffi/blitbuffer"] = {}
package.loaded["ui/geometry"] = { new = function(_geometry_class, rectangle) return rectangle end }
package.loaded["ui/gesturerange"] = { new = function(_range_class, options) return options end }
package.loaded["fleuron/screens/ui_metrics"] = {
    CONTENT_PADDING = 10, GAP = 10, TOUCH_TARGET_HEIGHT = 50, getFace = function() end,
}
local RadioButton = dofile("fleuron/widgets/radio_button.lua")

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

-- The button's texts: a list of the widgets and whether they are on one line.
local function buildTexts(width, title, detail)
    local button = RadioButton:new{ width = width, title = title, detail = detail }
    local texts = button[1][1][3]
    return texts, texts.align == nil, button
end

runTest("a detail with room after the title stays on its line", function()
    local texts, is_one_line, button = buildTexts(190, "Headpiece", "VO-08")
    assertEqual(is_one_line, true)
    assertEqual(texts[3].text, "VO-08")
    assertEqual(button.dimen.h, 50)
end)

runTest("a detail without room goes under the title and the button grows", function()
    local texts, is_one_line, button = buildTexts(189, "Headpiece", "VO-08")
    assertEqual(is_one_line, false)
    assertEqual(texts[1].text, "Headpiece")
    assertEqual(texts[2].text, "VO-08")
    assertEqual(button.dimen.h, 60)
end)

runTest("a title wider than the button takes more lines and the button grows with them", function()
    local _texts, is_one_line, button = buildTexts(140, "Vinheta de abertura", "VO-08")
    assertEqual(is_one_line, false)
    assertEqual(button.dimen.h, 90)
end)

runTest("a title without a detail needs only its own width", function()
    local _texts, is_one_line = buildTexts(130, "All books")
    assertEqual(is_one_line, true)
end)

runTest("without a width the button is as wide as its padding, mark and title", function()
    local _texts, is_one_line, button = buildTexts(nil, "Above")
    assertEqual(is_one_line, true)
    assertEqual(button.dimen.w, 80)
end)

runTest("a given minimum height replaces the touch target's height", function()
    assertEqual(RadioButton:new{ width = 200, minimum_height = 40, title = "Above" }.dimen.h, 40)
end)

runTest("a tap chooses another choice and does nothing on the chosen one", function()
    local tap_count = 0
    local function countTap() tap_count = tap_count + 1 end
    local other_button = RadioButton:new{ width = 200, title = "Tailpiece", callback = countTap }
    assertEqual(other_button:onTapSelect(), true)
    assertEqual(tap_count, 1)
    local chosen_button = RadioButton:new{ width = 200, title = "Headpiece", is_selected = true, callback = countTap }
    assertEqual(chosen_button:onTapSelect(), true)
    assertEqual(tap_count, 1)
end)

runTest("every tap on a checkbox counts", function()
    local tap_count = 0
    local checkbox = RadioButton:new{
        width = 200,
        title = "Horizontal",
        is_checkbox = true,
        is_selected = true,
        callback = function() tap_count = tap_count + 1 end,
    }
    checkbox:onTapSelect()
    assertEqual(tap_count, 1)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
