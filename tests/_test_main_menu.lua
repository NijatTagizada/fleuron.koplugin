-- Usage: cd into the plugin dir, then `lua tests/_test_main_menu.lua`.
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["ffi/util"] = {
    template = function(template_text, ...)
        local values = { ... }
        return (template_text:gsub("%%(%d)", function(position) return tostring(values[tonumber(position)]) end))
    end,
}
package.loaded["fleuron/screens/menu_icons"] = { ICON_FIELD = "fleuron_icon" }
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

-- Fake menu_actions answering with a fixed choice; records which screens were opened.
local function buildMenuActions(profile, is_following_all_books)
    local menu_state = { opened_screens = {} }
    menu_state.actions = {
        resolveActiveChoice = function() return profile, is_following_all_books end,
        openSettingsWindow = function() table.insert(menu_state.opened_screens, "settings") end,
        openAboutDialog = function() table.insert(menu_state.opened_screens, "about") end,
    }
    return menu_state
end

local function readRowText(profile, is_following_all_books)
    return MainMenu.buildMenuItem(MENU_TEXT, buildMenuActions(profile, is_following_all_books).actions).text_func()
end

runTest("row sits in the typeset menu and opens Presets, Check for updates and About", function()
    local menu_item = MainMenu.buildMenuItem(MENU_TEXT, buildMenuActions(nil, true).actions)
    assertEqual(menu_item.sorting_hint, "typeset")
    assertEqual(menu_item.callback, nil)
    assertEqual(#menu_item.sub_item_table, 3)
    assertEqual(menu_item.sub_item_table[1].text, "Presets")
    assertEqual(menu_item.sub_item_table[2].text, "Check for updates")
    assertEqual(menu_item.sub_item_table[3].text, "About")
end)

runTest("each submenu entry carries its icon", function()
    local submenu_items = MainMenu.buildMenuItem(MENU_TEXT, buildMenuActions(nil, true).actions).sub_item_table
    assertEqual(submenu_items[1].fleuron_icon, "presets")
    assertEqual(submenu_items[2].fleuron_icon, "check_for_updates")
    assertEqual(submenu_items[3].fleuron_icon, "about")
    for _index, submenu_item in ipairs(submenu_items) do
        local icon_file = io.open("fleuron/icons/" .. submenu_item.fleuron_icon .. ".svg", "r")
        assertEqual(icon_file ~= nil, true, submenu_item.fleuron_icon)
        icon_file:close()
    end
end)

runTest("Presets opens the settings window and About the about box", function()
    local menu_state = buildMenuActions(nil, true)
    local submenu_items = MainMenu.buildMenuItem(MENU_TEXT, menu_state.actions).sub_item_table
    submenu_items[1].callback()
    submenu_items[3].callback()
    assertEqual(menu_state.opened_screens[1], "settings")
    assertEqual(menu_state.opened_screens[2], "about")
end)

runTest("Check for updates is greyed out, the others are enabled", function()
    local submenu_items = MainMenu.buildMenuItem(MENU_TEXT, buildMenuActions(nil, true).actions).sub_item_table
    assertEqual(submenu_items[1].enabled, true)
    assertEqual(submenu_items[2].enabled, false)
    assertEqual(submenu_items[3].enabled, true)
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
