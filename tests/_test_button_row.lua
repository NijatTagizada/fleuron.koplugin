-- Usage: cd into the plugin dir, then `lua tests/_test_button_row.lua`.
-- A widget class whose instances are their options; kind tells which class made them.
local function stubWidgetClass(kind)
    return { new = function(_widget_class, options) options.kind = kind return options end }
end
package.loaded["ffi/blitbuffer"] = { COLOR_WHITE = "white", COLOR_LIGHT_GRAY = "light gray" }
package.loaded["ui/geometry"] = { new = function(_geometry_class, rectangle) return rectangle end }
package.loaded["ui/widget/horizontalgroup"] = {
    extend = function(_group_class, fields)
        fields.__index = fields
        function fields:new(options)
            setmetatable(options, self)
            options:init()
            return options
        end
        return fields
    end,
}
package.loaded["ui/widget/linewidget"] = stubWidgetClass("line")
package.loaded["fleuron/screens/ui_metrics"] = { SEPARATOR_LINE_HEIGHT = 2, TOUCH_TARGET_HEIGHT = 50 }
package.loaded["fleuron/widgets/control_button"] = stubWidgetClass("text button")
package.loaded["fleuron/widgets/icon_text_button"] = stubWidgetClass("icon button")
local ButtonRow = dofile("fleuron/widgets/button_row.lua")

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

runTest("a window's buttons are bold and share the whole width", function()
    local button_row = ButtonRow:new{ width = 600, buttons = { { text = "Cancel" }, { text = "Apply", is_preselected = true } } }
    assertEqual(#button_row, 2)
    assertEqual(button_row[1].width, 300)
    assertEqual(button_row[1].text_font_bold, true)
    assertEqual(button_row[1].enabled, true)
    assertEqual(button_row[2].preselect, true)
end)

runTest("a popup's buttons are not bold and have a line between them", function()
    local button_row = ButtonRow:new{ width = 482, is_in_popup = true, buttons = { { text = "Cancel" }, { text = "Delete" } } }
    assertEqual(#button_row, 3)
    assertEqual(button_row[1].width, 240)
    assertEqual(button_row[1].text_font_bold, false)
    assertEqual(button_row[2].kind, "line")
    assertEqual(button_row[2].dimen.w, 2)
    assertEqual(button_row[3].text, "Delete")
end)

runTest("a button with an icon name gets its icon and can be disabled", function()
    local button_row = ButtonRow:new{
        width = 480,
        is_in_popup = true,
        buttons = { { text = "Rename", icon_name = "rename", is_enabled = false } },
    }
    assertEqual(button_row[1].kind, "icon button")
    assertEqual(button_row[1].icon_name, "rename")
    assertEqual(button_row[1].enabled, false)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
