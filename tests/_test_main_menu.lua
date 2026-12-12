-- Usage: cd into the plugin dir, then `lua tests/_test_main_menu.lua`.
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["ffi/util"] = {
    template = function(template_text, ...)
        local values = { ... }
        return (template_text:gsub("%%(%d)", function(position) return tostring(values[tonumber(position)]) end))
    end,
}
local MainMenu = dofile("fleuron/screens/main_menu.lua")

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

local MENU_TEXT = "Fleuron"
local CLASSIC = { name = "Classic" }

-- Fake menu_actions answering with a fixed choice; counts how often the settings window was opened.
local function buildMenuActions(profile, is_following_all_books)
    local menu_state = { opened_window_count = 0 }
    menu_state.actions = {
        resolveActiveChoice = function() return profile, is_following_all_books end,
        openSettingsWindow = function() menu_state.opened_window_count = menu_state.opened_window_count + 1 end,
    }
    return menu_state
end

local function readRowText(profile, is_following_all_books)
    return MainMenu.buildMenuItem(MENU_TEXT, buildMenuActions(profile, is_following_all_books).actions).text_func()
end

runTest("row sits in the typeset menu and opens the settings window", function()
    local menu_state = buildMenuActions(nil, true)
    local menu_item = MainMenu.buildMenuItem(MENU_TEXT, menu_state.actions)
    assertEqual(menu_item.sorting_hint, "typeset")
    assertEqual(menu_item.sub_item_table, nil)
    menu_item.callback()
    assertEqual(menu_state.opened_window_count, 1)
end)

runTest("row shows the profile and that it comes from all books", function()
    assertEqual(readRowText(CLASSIC, true), "Fleuron: Classic · all books")
    assertEqual(readRowText(nil, true), "Fleuron: Off · all books")
end)

runTest("row shows the book's own choice", function()
    assertEqual(readRowText(CLASSIC, false), "Fleuron: Classic · this book")
    assertEqual(readRowText(nil, false), "Fleuron: Off · this book")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
