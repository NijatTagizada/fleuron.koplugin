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

-- Fake menu_actions over plain state; records every choice.
local function buildMenuActions(all_books_profile_id, book_profile_id)
    local menu_state = { all_books_profile_id = all_books_profile_id, book_profile_id = book_profile_id }
    menu_state.actions = {
        collectProfiles = function()
            return { CLASSIC, MY_PROFILE }, { [CLASSIC.id] = CLASSIC, [MY_PROFILE.id] = MY_PROFILE }
        end,
        readAllBooksProfileId = function() return menu_state.all_books_profile_id end,
        readBookProfileId = function() return menu_state.book_profile_id end,
        chooseAllBooksProfile = function(profile_id) menu_state.all_books_profile_id = profile_id end,
        chooseBookProfile = function(profile_id) menu_state.book_profile_id = profile_id end,
    }
    return menu_state
end

local function readItemText(item)
    return item.text_func and item.text_func() or item.text
end

local function findCheckedTexts(items)
    local checked_texts = {}
    for _index, item in ipairs(items) do
        if item.checked_func() then
            table.insert(checked_texts, readItemText(item))
        end
    end
    return table.concat(checked_texts, ", ")
end

runTest("menu sits in the typeset menu with two rows", function()
    local menu_item = MainMenu.buildMenuItem(MENU_TEXT, buildMenuActions(nil, nil).actions)
    assertEqual(menu_item.text, MENU_TEXT)
    assertEqual(menu_item.sorting_hint, "typeset")
    assertEqual(#menu_item.sub_item_table, 2)
end)

runTest("fresh install shows off everywhere", function()
    local menu_item = MainMenu.buildMenuItem(MENU_TEXT, buildMenuActions(nil, nil).actions)
    local all_books_row, book_row = menu_item.sub_item_table[1], menu_item.sub_item_table[2]
    assertEqual(readItemText(all_books_row), "All books: Off")
    assertEqual(readItemText(book_row), "This book: same as all books (Off)")
    assertEqual(findCheckedTexts(all_books_row.sub_item_table), "Off")
    assertEqual(findCheckedTexts(book_row.sub_item_table), "Same as all books (Off)")
end)

runTest("all books row lists off and every profile and saves the choice", function()
    local menu_state = buildMenuActions(nil, nil)
    local all_books_row = MainMenu.buildMenuItem(MENU_TEXT, menu_state.actions).sub_item_table[1]
    assertEqual(#all_books_row.sub_item_table, 3)
    all_books_row.sub_item_table[3].callback()
    assertEqual(menu_state.all_books_profile_id, MY_PROFILE.id)
    assertEqual(readItemText(all_books_row), "All books: Mine")
    assertEqual(findCheckedTexts(all_books_row.sub_item_table), "Mine")
    all_books_row.sub_item_table[1].callback()
    assertEqual(menu_state.all_books_profile_id, OFF_PROFILE_ID)
end)

runTest("book row saves its own choice and same as all books clears it", function()
    local menu_state = buildMenuActions(CLASSIC.id, nil)
    local book_row = MainMenu.buildMenuItem(MENU_TEXT, menu_state.actions).sub_item_table[2]
    assertEqual(#book_row.sub_item_table, 4)
    book_row.sub_item_table[2].callback()
    assertEqual(menu_state.book_profile_id, OFF_PROFILE_ID)
    assertEqual(readItemText(book_row), "This book: Off")
    book_row.sub_item_table[4].callback()
    assertEqual(readItemText(book_row), "This book: Mine")
    book_row.sub_item_table[1].callback()
    assertEqual(menu_state.book_profile_id, nil)
    assertEqual(readItemText(book_row), "This book: same as all books (Classic)")
end)

runTest("deleted profiles are shown as what is really used", function()
    local menu_item = MainMenu.buildMenuItem(MENU_TEXT, buildMenuActions("deleted_profile", "also_deleted").actions)
    local all_books_row, book_row = menu_item.sub_item_table[1], menu_item.sub_item_table[2]
    assertEqual(readItemText(all_books_row), "All books: Classic")
    assertEqual(readItemText(book_row), "This book: same as all books (Classic)")
    assertEqual(findCheckedTexts(book_row.sub_item_table), "Same as all books (Classic)")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
