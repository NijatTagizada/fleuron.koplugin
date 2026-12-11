-- Usage: cd into the plugin dir, then `lua tests/_test_main_menu.lua`.
local CLASSIC_ID = "classic"
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["ffi/util"] = {
    template = function(template_text, ...)
        local values = { ... }
        return (template_text:gsub("%%(%d)", function(position) return tostring(values[tonumber(position)]) end))
    end,
}
package.loaded["fleuron/profile_resolver"] = dofile("fleuron/profile_resolver.lua")
package.loaded["fleuron/builtin_profiles"] = { DEFAULT_PROFILE_ID = CLASSIC_ID }
local MainMenu = dofile("fleuron/main_menu.lua")

local MENU_TEXT = "Fleuron"
local OFF_PROFILE_ID = package.loaded["fleuron/profile_resolver"].OFF_PROFILE_ID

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

local CLASSIC = { id = CLASSIC_ID, name = "Classic" }
local MY_PROFILE = { id = "my_profile", name = "Mine" }

-- Fake menu_actions over plain state; counts how often the settings window was opened.
local function buildMenuActions(all_books_profile_id, book_profile_id)
    local menu_state = { opened_window_count = 0 }
    menu_state.actions = {
        collectProfiles = function()
            return { CLASSIC, MY_PROFILE }, { [CLASSIC.id] = CLASSIC, [MY_PROFILE.id] = MY_PROFILE }
        end,
        readAllBooksProfileId = function() return all_books_profile_id end,
        readBookProfileId = function() return book_profile_id end,
        openSettingsWindow = function() menu_state.opened_window_count = menu_state.opened_window_count + 1 end,
    }
    return menu_state
end

local function readRowText(all_books_profile_id, book_profile_id)
    return MainMenu.buildMenuItem(MENU_TEXT, buildMenuActions(all_books_profile_id, book_profile_id).actions).text_func()
end

runTest("row sits in the typeset menu and opens the settings window", function()
    local menu_state = buildMenuActions(nil, nil)
    local menu_item = MainMenu.buildMenuItem(MENU_TEXT, menu_state.actions)
    assertEqual(menu_item.sorting_hint, "typeset")
    assertEqual(menu_item.sub_item_table, nil)
    menu_item.callback()
    assertEqual(menu_state.opened_window_count, 1)
end)

runTest("fresh install shows off for all books", function()
    assertEqual(readRowText(nil, nil), "Fleuron: Off · all books")
end)

runTest("book without its own choice shows the all-books profile", function()
    assertEqual(readRowText(CLASSIC.id, nil), "Fleuron: Classic · all books")
end)

runTest("book with its own choice shows it", function()
    assertEqual(readRowText(CLASSIC.id, OFF_PROFILE_ID), "Fleuron: Off · this book")
    assertEqual(readRowText(CLASSIC.id, MY_PROFILE.id), "Fleuron: Mine · this book")
end)

runTest("deleted profiles are shown as what is really used", function()
    assertEqual(readRowText("deleted_profile", "also_deleted"), "Fleuron: Classic · all books")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
