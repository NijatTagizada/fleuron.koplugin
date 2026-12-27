-- Usage: cd into the plugin dir, then `lua tests/_test_profile_menu.lua`.
local CLASSIC = { id = "classic", name = "Classic" }
local MY_PROFILE = { id = "custom_1", name = "Mine" }
local RENAME_INDEX, DUPLICATE_INDEX, DELETE_INDEX = 1, 2, 3
local CANCEL_INDEX, CONFIRM_INDEX = 1, 2
local shown_dialogs = {}
local name_dialog_calls = {}
local profile_changes = {}
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["ffi/util"] = {
    template = function(template_text, value) return (template_text:gsub("%%1", value)) end,
}
package.loaded["ui/uimanager"] = { show = function(_uimanager, dialog) table.insert(shown_dialogs, dialog) end }
package.loaded["fleuron/core/builtin_profiles"] = { PROFILES = { CLASSIC } }
package.loaded["fleuron/core/profile_draft"] = {
    new = function(profile) return { copyOrnaments = function() return "ornaments of " .. profile.id end } end,
}
package.loaded["fleuron/core/custom_profiles"] = {
    saveNewProfile = function(settings_store, name, ornaments)
        table.insert(profile_changes, { "new", settings_store, name, ornaments })
        return "custom_2"
    end,
    renameProfile = function(settings_store, profile_id, name)
        table.insert(profile_changes, { "rename", settings_store, profile_id, name })
    end,
    deleteProfile = function(settings_store, profile_id)
        table.insert(profile_changes, { "delete", settings_store, profile_id })
    end,
}
package.loaded["fleuron/screens/profile_name_dialog"] = {
    show = function(title, name, on_save)
        table.insert(name_dialog_calls, { title = title, name = name, on_save = on_save })
    end,
}
package.loaded["fleuron/screens/ui_texts"] = { CANCEL = "Cancel" }
package.loaded["fleuron/widgets/popup_dialog"] = { new = function(_dialog_class, options) return options end }
local ProfileMenu = dofile("fleuron/screens/profile_menu.lua")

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

local function resetRecords()
    shown_dialogs, name_dialog_calls, profile_changes = {}, {}, {}
end

-- Shows the menu for the profile and returns the menu dialog plus counters of the callbacks.
local function showMenu(profile)
    resetRecords()
    local callback_counts = { rename = 0, delete = 0 }
    local settings_store = {}
    ProfileMenu.show(settings_store, profile, {
        on_rename = function() callback_counts.rename = callback_counts.rename + 1 end,
        on_duplicate = function(new_profile_id) callback_counts.duplicate_id = new_profile_id end,
        on_delete = function() callback_counts.delete = callback_counts.delete + 1 end,
    })
    return shown_dialogs[1], callback_counts, settings_store
end

local function findMenuButton(menu_dialog, button_index)
    return menu_dialog.button_rows[button_index][1]
end

runTest("a custom profile's menu has its name and every action enabled", function()
    local menu_dialog = showMenu(MY_PROFILE)
    assertEqual(menu_dialog.title, MY_PROFILE.name)
    assertEqual(findMenuButton(menu_dialog, RENAME_INDEX).is_enabled, true)
    assertEqual(findMenuButton(menu_dialog, DUPLICATE_INDEX).is_enabled, true)
    assertEqual(findMenuButton(menu_dialog, DELETE_INDEX).is_enabled, true)
end)

runTest("a built-in preset can only be duplicated, off has no action", function()
    for _index, case in ipairs({
        { profile = CLASSIC, title = CLASSIC.name, can_duplicate = true },
        { profile = nil, title = "Off", can_duplicate = false },
    }) do
        local menu_dialog = showMenu(case.profile)
        assertEqual(menu_dialog.title, case.title)
        assertEqual(findMenuButton(menu_dialog, RENAME_INDEX).is_enabled, false, case.title)
        assertEqual(findMenuButton(menu_dialog, DUPLICATE_INDEX).is_enabled, case.can_duplicate, case.title)
        assertEqual(findMenuButton(menu_dialog, DELETE_INDEX).is_enabled, false, case.title)
    end
end)

runTest("every action has an icon", function()
    local menu_dialog = showMenu(MY_PROFILE)
    for _index, button_row in ipairs(menu_dialog.button_rows) do
        local icon_file = io.open("fleuron/icons/" .. tostring(button_row[1].icon_name) .. ".svg", "r")
        assertEqual(icon_file ~= nil, true, button_row[1].text)
        icon_file:close()
    end
end)

runTest("rename asks with the current name, then saves by id and reports it", function()
    local menu_dialog, callback_counts, settings_store = showMenu(MY_PROFILE)
    findMenuButton(menu_dialog, RENAME_INDEX).callback()
    assertEqual(name_dialog_calls[1].title, "Rename profile")
    assertEqual(name_dialog_calls[1].name, MY_PROFILE.name)
    assertEqual(#profile_changes, 0)
    name_dialog_calls[1].on_save("Ours")
    assertEqual(profile_changes[1][1], "rename")
    assertEqual(profile_changes[1][2], settings_store)
    assertEqual(profile_changes[1][3], MY_PROFILE.id)
    assertEqual(profile_changes[1][4], "Ours")
    assertEqual(callback_counts.rename, 1)
end)

runTest("duplicate asks for a new name, then saves the ornaments under it and reports the new id", function()
    for _index, profile in ipairs({ MY_PROFILE, CLASSIC }) do
        local menu_dialog, callback_counts, settings_store = showMenu(profile)
        findMenuButton(menu_dialog, DUPLICATE_INDEX).callback()
        assertEqual(name_dialog_calls[1].title, "Duplicate profile")
        assertEqual(name_dialog_calls[1].name, "")
        assertEqual(#profile_changes, 0)
        name_dialog_calls[1].on_save("Second")
        assertEqual(profile_changes[1][1], "new")
        assertEqual(profile_changes[1][2], settings_store)
        assertEqual(profile_changes[1][3], "Second")
        assertEqual(profile_changes[1][4], "ornaments of " .. profile.id)
        assertEqual(callback_counts.duplicate_id, "custom_2")
    end
end)

runTest("delete asks first and cancel changes nothing", function()
    local menu_dialog, callback_counts = showMenu(MY_PROFILE)
    findMenuButton(menu_dialog, DELETE_INDEX).callback()
    local confirm_dialog = shown_dialogs[2]
    assertEqual(confirm_dialog.title, "Delete profile \"Mine\"?")
    assertEqual(confirm_dialog.button_rows[1][CANCEL_INDEX].callback, nil)
    assertEqual(#profile_changes, 0)
    assertEqual(callback_counts.delete, 0)
end)

runTest("confirmed delete removes the profile by id and reports it", function()
    local menu_dialog, callback_counts, settings_store = showMenu(MY_PROFILE)
    findMenuButton(menu_dialog, DELETE_INDEX).callback()
    shown_dialogs[2].button_rows[1][CONFIRM_INDEX].callback()
    assertEqual(profile_changes[1][1], "delete")
    assertEqual(profile_changes[1][2], settings_store)
    assertEqual(profile_changes[1][3], MY_PROFILE.id)
    assertEqual(callback_counts.delete, 1)
    assertEqual(callback_counts.rename, 0)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
