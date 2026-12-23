-- Usage: cd into the plugin dir, then `lua tests/_test_category_button.lua`.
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
local shown_dialogs = {}
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["ui/uimanager"] = { show = function(_uimanager, dialog) table.insert(shown_dialogs, dialog) end }
package.loaded["fleuron/screens/ui_metrics"] = { GAP = 10 }
package.loaded["fleuron/widgets/framed_button"] = stubWidgetClass()
package.loaded["fleuron/widgets/framed_button"].init = function() end
package.loaded["fleuron/widgets/popup_dialog"] = { new = function(_dialog_class, options) return options end }
local CategoryButton = dofile("fleuron/widgets/category_button.lua")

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

local CATEGORIES = {
    listCategories = function()
        return { { id = "all", text = "All" }, { id = "floral", text = "Floral" }, { id = "rustic", text = "Rustic" } }
    end,
    findText = function(category_id) return "Name of " .. category_id end,
}

local function buildButton(on_choose)
    shown_dialogs = {}
    return CategoryButton:new{
        line_width = 320,
        categories = CATEGORIES,
        category_id = "floral",
        on_choose = on_choose,
    }
end

runTest("the button names the chosen category and takes a third of the line", function()
    local button = buildButton()
    assertEqual(button.text, "Name of floral ▾")
    assertEqual(button.width, 100)
end)

runTest("a tap lists the categories in two columns with the chosen one marked", function()
    buildButton().callback()
    local button_rows = shown_dialogs[1].button_rows
    assertEqual(#button_rows, 2)
    assertEqual(button_rows[1][1].text, "All")
    assertEqual(button_rows[1][2].text, "✓ Floral")
    assertEqual(button_rows[2][1].text, "Rustic")
    assertEqual(button_rows[2][2], nil)
end)

runTest("choosing a category passes on its id", function()
    local chosen_ids = {}
    buildButton(function(category_id) table.insert(chosen_ids, category_id) end).callback()
    shown_dialogs[1].button_rows[2][1].callback()
    assertEqual(chosen_ids[1], "rustic")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
