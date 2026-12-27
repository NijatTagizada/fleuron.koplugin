-- Usage: cd into the plugin dir, then `lua tests/_test_main_menu.lua`.
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["ffi/util"] = {
    template = function(template_text, ...)
        local values = { ... }
        return (template_text:gsub("%%(%d)", function(position) return tostring(values[tonumber(position)]) end))
    end,
}
package.loaded["util"] = {
    splitToChars = function(text)
        local characters = {}
        for character in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
            table.insert(characters, character)
        end
        return characters
    end,
}
package.loaded["ui/widget/menu"] = {
    getMenuText = function(item)
        if item.sub_item_table then
            return item.text .. " ▸"
        end
        return item.text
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
    local menu_state = { opened_screens = {}, is_gallery_preview_shown = true }
    menu_state.actions = {
        resolveActiveChoice = function() return profile, is_following_all_books end,
        openProfilesWindow = function() table.insert(menu_state.opened_screens, "profiles") end,
        openOrnamentsWindow = function() table.insert(menu_state.opened_screens, "ornaments") end,
        openFrameWindow = function() table.insert(menu_state.opened_screens, "frame") end,
        openCornersWindow = function() table.insert(menu_state.opened_screens, "corners") end,
        isGalleryPreviewShown = function() return menu_state.is_gallery_preview_shown end,
        saveIsGalleryPreviewShown = function(is_shown) menu_state.is_gallery_preview_shown = is_shown end,
        checkForUpdates = function() table.insert(menu_state.opened_screens, "updates") end,
        openAboutDialog = function() table.insert(menu_state.opened_screens, "about") end,
    }
    return menu_state
end

local function readRowText(profile, is_following_all_books)
    return MainMenu.buildMenuItem(MENU_TEXT, buildMenuActions(profile, is_following_all_books).actions).text_func()
end

runTest("row sits in the typeset menu and opens its entries in order", function()
    local menu_item = MainMenu.buildMenuItem(MENU_TEXT, buildMenuActions(nil, true).actions)
    assertEqual(menu_item.sorting_hint, "typeset")
    assertEqual(menu_item.callback, nil)
    assertEqual(#menu_item.sub_item_table, 7)
    assertEqual(menu_item.sub_item_table[1].text, "Ornaments ▸")
    assertEqual(menu_item.sub_item_table[2].text, "Frame ▸")
    assertEqual(menu_item.sub_item_table[3].text, "Corners ▸")
    assertEqual(menu_item.sub_item_table[4].text, "Profiles ▸")
    assertEqual(menu_item.sub_item_table[5].text, "Settings")
    assertEqual(menu_item.sub_item_table[6].text, "Check for updates")
    assertEqual(menu_item.sub_item_table[7].text, "About")
end)

runTest("each submenu entry carries its icon", function()
    local submenu_items = MainMenu.buildMenuItem(MENU_TEXT, buildMenuActions(nil, true).actions).sub_item_table
    assertEqual(submenu_items[1].fleuron_icon, "ornaments")
    assertEqual(submenu_items[2].fleuron_icon, "frame")
    assertEqual(submenu_items[3].fleuron_icon, "corners")
    assertEqual(submenu_items[4].fleuron_icon, "profiles")
    assertEqual(submenu_items[5].fleuron_icon, "settings")
    assertEqual(submenu_items[6].fleuron_icon, "check_for_updates")
    assertEqual(submenu_items[7].fleuron_icon, "about")
    for _index, submenu_item in ipairs(submenu_items) do
        local icon_file = io.open("fleuron/icons/" .. tostring(submenu_item.fleuron_icon) .. ".svg", "r")
        assertEqual(icon_file ~= nil, true, submenu_item.text)
        icon_file:close()
    end
end)

runTest("each entry opens its screen", function()
    local menu_state = buildMenuActions(nil, true)
    local submenu_items = MainMenu.buildMenuItem(MENU_TEXT, menu_state.actions).sub_item_table
    for _index, submenu_item in ipairs(submenu_items) do
        if submenu_item.callback then
            submenu_item.callback()
        end
    end
    assertEqual(table.concat(menu_state.opened_screens, " "), "ornaments frame corners profiles updates about")
end)

runTest("Settings holds a gallery preview checkbox that turns the preview off and on", function()
    local menu_state = buildMenuActions(nil, true)
    local settings_items = MainMenu.buildMenuItem(MENU_TEXT, menu_state.actions).sub_item_table[5].sub_item_table
    assertEqual(#settings_items, 1)
    local preview_item = settings_items[1]
    assertEqual(preview_item.text, "Show preview in Gallery")
    assertEqual(preview_item.checked_func(), true)
    preview_item.callback()
    assertEqual(menu_state.is_gallery_preview_shown, false)
    assertEqual(preview_item.checked_func(), false)
    preview_item.callback()
    assertEqual(menu_state.is_gallery_preview_shown, true)
end)

runTest("row shows the profile and that it comes from all books", function()
    assertEqual(readRowText(CLASSIC, true), "Fleuron: Classic · all books")
    assertEqual(readRowText(nil, true), "Fleuron: Off · all books")
end)

runTest("row shows the book's own choice", function()
    assertEqual(readRowText(CLASSIC, false), "Fleuron: Classic · this book")
    assertEqual(readRowText(nil, false), "Fleuron: Off · this book")
end)

runTest("a long name is cut, so the row still shows what the choice is for", function()
    assertEqual(readRowText({ name = "Exactly twenty four char" }, true), "Fleuron: Exactly twenty four char · all books")
    assertEqual(readRowText({ name = "Exactly twenty five chars" }, true), "Fleuron: Exactly twenty five cha… · all books")
    assertEqual(readRowText({ name = string.rep("ş", 30) }, false), "Fleuron: " .. string.rep("ş", 23) .. "… · this book")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
