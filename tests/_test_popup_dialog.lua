-- Usage: cd into the plugin dir, then `lua tests/_test_popup_dialog.lua`.
local events = {}
local created_button_rows = {}
local screen_size = { w = 600, h = 800 }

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
        options.key_events = options.key_events or {}
        setmetatable(options, self)
        if options.init then
            options:init()
        end
        return options
    end
    return widget_class
end
for _index, module_name in ipairs({
    "ui/widget/container/centercontainer", "ui/widget/container/framecontainer", "ui/widget/container/inputcontainer",
    "ui/widget/horizontalgroup", "ui/widget/horizontalspan", "ui/widget/textboxwidget", "ui/widget/verticalgroup",
    "fleuron/widgets/control_button", "fleuron/widgets/separator_line",
}) do
    package.loaded[module_name] = stubWidgetClass()
end
package.loaded["ffi/blitbuffer"] = {}
package.loaded["device"] = {
    screen = { getSize = function() return screen_size end },
    hasKeys = function() return false end,
}
package.loaded["ui/geometry"] = { new = function(_geometry_class, rectangle) return rectangle end }
package.loaded["ui/gesturerange"] = { new = function(_range_class, options) return options end }
package.loaded["ui/uimanager"] = {
    close = function(_uimanager, widget) table.insert(events, { "close", widget }) end,
    setDirty = function() end,
}
package.loaded["fleuron/screens/ui_metrics"] = {
    POPUP_WIDTH = 480, CONTENT_PADDING = 10, TOUCH_TARGET_HEIGHT = 50, getFace = function() return { size = 20 } end,
}
package.loaded["fleuron/widgets/button_row"] = {
    new = function(_row_class, options)
        table.insert(created_button_rows, options)
        return options
    end,
}
local PopupDialog = dofile("fleuron/widgets/popup_dialog.lua")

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

local function buildDialog(button_rows)
    events, created_button_rows = {}, {}
    return PopupDialog:new{ title = "Title", button_rows = button_rows }
end

-- A tap gesture whose position is inside the dialog's box or not.
local function buildTap(is_inside_box)
    return { pos = { notIntersectWith = function() return not is_inside_box end } }
end

runTest("each button row gets the popup's width and the buttons' texts and states", function()
    buildDialog({ { { text = "Rename", icon_name = "rename", is_enabled = false } }, { { text = "Cancel" }, { text = "Delete" } } })
    assertEqual(#created_button_rows, 2)
    assertEqual(created_button_rows[1].width, 480)
    assertEqual(created_button_rows[1].buttons[1].text, "Rename")
    assertEqual(created_button_rows[1].buttons[1].icon_name, "rename")
    assertEqual(created_button_rows[1].buttons[1].is_enabled, false)
    assertEqual(created_button_rows[1].is_in_popup, true)
    assertEqual(#created_button_rows[2].buttons, 2)
    assertEqual(created_button_rows[2].buttons[2].text, "Delete")
end)

runTest("a button closes the dialog before its own callback runs", function()
    local dialog = buildDialog({ { { text = "Delete", callback = function() table.insert(events, { "callback" }) end } } })
    created_button_rows[1].buttons[1].callback()
    assertEqual(#events, 2)
    assertEqual(events[1][1], "close")
    assertEqual(events[1][2], dialog)
    assertEqual(events[2][1], "callback")
end)

runTest("a button without a callback only closes the dialog", function()
    buildDialog({ { { text = "Cancel" } } })
    created_button_rows[1].buttons[1].callback()
    assertEqual(#events, 1)
    assertEqual(events[1][1], "close")
end)

runTest("a tap outside the box closes the dialog, a tap inside does not", function()
    local dialog = buildDialog({ { { text = "OK" } } })
    dialog.popup_frame.dimen = {}
    assertEqual(dialog:onTapClose(nil, buildTap(true)), true)
    assertEqual(#events, 0)
    assertEqual(dialog:onTapClose(nil, buildTap(false)), true)
    assertEqual(#events, 1)
    assertEqual(events[1][1], "close")
end)

runTest("an open dialog moves to the middle of the screen when its size changes", function()
    local dialog = buildDialog({ { { text = "OK" } } })
    screen_size = { w = 800, h = 600 }
    local is_handled = dialog:onScreenResize()
    screen_size = { w = 600, h = 800 }
    assertEqual(is_handled, false)
    assertEqual(dialog[1].dimen.w, 800)
    assertEqual(dialog[1].dimen.h, 600)
    assertEqual(dialog[1][1], dialog.popup_frame)
end)

-- The title row: the room left of the title, the title's frame, the close button.
local function readTitleRow(dialog)
    return dialog.popup_frame[1][1]
end

runTest("the title stands in the middle, between the close button and as much room", function()
    local title_row = readTitleRow(buildDialog({}))
    local title_text = title_row[2][1]
    assertEqual(title_text.text, "Title")
    assertEqual(title_text.bold, true)
    assertEqual(title_text.width, 380)
    assertEqual(title_row[1].width, title_row[3].width)
end)

runTest("the close button closes the dialog", function()
    readTitleRow(buildDialog({}))[3].callback()
    assertEqual(#events, 1)
    assertEqual(events[1][1], "close")
end)

runTest("the message stands under the title's line, a dialog without one has only the title", function()
    local parts = PopupDialog:new{ title = "Title", message = "Message", button_rows = {} }.popup_frame[1]
    assertEqual(#parts, 3)
    assertEqual(parts[3][1].text, "Message")
    assertEqual(#buildDialog({}).popup_frame[1], 2)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
