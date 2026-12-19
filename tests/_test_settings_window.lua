-- Usage: cd into the plugin dir, then `lua tests/_test_settings_window.lua`.
-- Checks the window's decisions (Apply, profile menu, delete) with KOReader widgets and the tabs stubbed.
local OFF_PROFILE_ID = "off"
local CLASSIC = { id = "classic", name = "Classic" }
local NEW_PROFILE_ID = "custom_2"
local shown_widgets, closed_widgets = {}, {}
local menu_calls, name_dialog_calls, created_presets_tabs = {}, {}, {}
local saved_ornaments_ids, new_profile_names = {}, {}
local is_saving_ornaments = false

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
for _index, module_name in ipairs({
    "ui/widget/container/framecontainer", "ui/widget/container/inputcontainer", "ui/widget/titlebar",
    "ui/widget/horizontalgroup", "ui/widget/horizontalspan", "ui/widget/verticalgroup", "ui/widget/verticalspan",
    "fleuron/screens/gallery_tab", "fleuron/screens/layout_tab", "fleuron/widgets/choice_row",
    "fleuron/widgets/control_button", "fleuron/widgets/filled_button",
}) do
    package.loaded[module_name] = stubWidgetClass()
end
package.loaded["fleuron/widgets/choice_row"].STYLE = {}
package.loaded["fleuron/screens/presets_tab"] = {
    new = function(_tab_class, options)
        table.insert(created_presets_tabs, options)
        return options
    end,
}
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["ffi/blitbuffer"] = {}
package.loaded["device"] = {
    screen = { getSize = function() return { w = 600, h = 800 } end },
    hasKeys = function() return false end,
}
package.loaded["ui/geometry"] = { new = function(_geometry_class, rectangle) return rectangle end }
package.loaded["ui/uimanager"] = {
    show = function(_uimanager, widget) table.insert(shown_widgets, widget) end,
    close = function(_uimanager, widget) table.insert(closed_widgets, widget) end,
    setDirty = function() end,
}
package.loaded["fleuron/core/builtin_profiles"] = { PROFILES = { CLASSIC } }
package.loaded["fleuron/core/ornament_role"] = { HEADPIECE = "headpiece" }
package.loaded["fleuron/core/ornament_categories"] = { ALL = "all" }
package.loaded["fleuron/core/custom_profiles"] = {
    saveOrnaments = function(_settings_store, profile_id)
        table.insert(saved_ornaments_ids, profile_id)
        return is_saving_ornaments
    end,
    saveNewProfile = function(_settings_store, name)
        table.insert(new_profile_names, name)
        return NEW_PROFILE_ID
    end,
}
package.loaded["fleuron/screens/profile_menu"] = {
    show = function(settings_store, profile, on_rename, on_delete)
        table.insert(menu_calls, { settings_store = settings_store, profile = profile, on_rename = on_rename,
            on_delete = on_delete })
    end,
}
package.loaded["fleuron/screens/profile_name_dialog"] = {
    show = function(title, name, on_save)
        table.insert(name_dialog_calls, { title = title, name = name, on_save = on_save })
    end,
}
package.loaded["fleuron/screens/ui_metrics"] = { CONTENT_PADDING = 10 }
package.loaded["fleuron/screens/ui_texts"] = { CANCEL = "Cancel" }
package.loaded["fleuron/widgets/popup_dialog"] = { new = function(_dialog_class, options) return options end }

-- The draft the window makes; the test sets what it reports.
local fake_draft
package.loaded["fleuron/core/profile_draft"] = {
    new = function(profile)
        fake_draft = {
            source_profile_id = profile and profile.id or OFF_PROFILE_ID,
            is_modified = false,
            has_ornament = true,
        }
        function fake_draft:getSourceProfileId() return self.source_profile_id end
        function fake_draft:isModified() return self.is_modified end
        function fake_draft:hasOrnament() return self.has_ornament end
        function fake_draft:copyOrnaments() return {} end
        function fake_draft:chooseProfile(chosen_profile)
            self.source_profile_id = chosen_profile and chosen_profile.id or OFF_PROFILE_ID
        end
        return fake_draft
    end,
}
-- What ActiveChoice reports for the book: the test sets it before opening the window.
local active_profile, is_following_all_books
package.loaded["fleuron/core/active_choice"] = {
    resolve = function() return active_profile, is_following_all_books end,
}
package.loaded["fleuron/core/profile_catalog"] = dofile("fleuron/core/profile_catalog.lua")
local SettingsWindow = dofile("fleuron/screens/settings_window.lua")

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

-- Opens the window on a book showing the profile (nil for off) with these saved custom profiles.
-- Returns the window, the list of on_apply calls and a counter of on_profile_delete calls.
local function openWindow(profile, custom_profiles)
    shown_widgets, closed_widgets = {}, {}
    menu_calls, name_dialog_calls, created_presets_tabs = {}, {}, {}
    saved_ornaments_ids, new_profile_names = {}, {}
    active_profile, is_following_all_books = profile, true
    local settings_store = { custom_profiles = custom_profiles or {}, is_gallery_preview_shown = true }
    function settings_store:readCustomProfiles() return self.custom_profiles end
    function settings_store:readIsGalleryPreviewShown() return self.is_gallery_preview_shown end
    local applied_choices = {}
    local delete_counter = { count = 0 }
    local window = SettingsWindow:new{
        title = "Fleuron",
        settings_store = settings_store,
        on_apply = function(profile_id, is_for_all_books)
            table.insert(applied_choices, { profile_id = profile_id, is_for_all_books = is_for_all_books })
        end,
        on_profile_delete = function() delete_counter.count = delete_counter.count + 1 end,
    }
    return window, applied_choices, delete_counter
end

runTest("only the Gallery tab follows the gallery preview setting", function()
    local window = openWindow(CLASSIC)
    window.settings_store.is_gallery_preview_shown = false
    window.selected_tab_index = 2
    assertEqual(window:buildTabContent().is_preview_shown, false)
    window.settings_store.is_gallery_preview_shown = true
    assertEqual(window:buildTabContent().is_preview_shown, true)
    window.selected_tab_index = 3
    assertEqual(window:buildTabContent().is_preview_shown, nil)
end)

runTest("the Gallery tab opens on All and keeps the category chosen while the window is open", function()
    local window = openWindow(CLASSIC)
    window.selected_tab_index = 2
    local gallery_tab = window:buildTabContent()
    assertEqual(gallery_tab.category_id, "all")
    gallery_tab.on_category_change("floral")
    assertEqual(window:buildTabContent().category_id, "floral")
end)

runTest("an unchanged draft is applied as it is and closes the window", function()
    local window, applied_choices = openWindow(CLASSIC)
    window:applyDraft()
    assertEqual(#applied_choices, 1)
    assertEqual(applied_choices[1].profile_id, CLASSIC.id)
    assertEqual(applied_choices[1].is_for_all_books, true)
    assertEqual(closed_widgets[1], window)
    assertEqual(#saved_ornaments_ids, 0)
end)

runTest("an unchanged off draft is applied even without ornaments", function()
    local window, applied_choices = openWindow(nil)
    fake_draft.has_ornament = false
    window:applyDraft()
    assertEqual(applied_choices[1].profile_id, OFF_PROFILE_ID)
end)

runTest("a changed draft without any ornament is not saved and shows a warning", function()
    local window, applied_choices = openWindow(CLASSIC)
    fake_draft.is_modified, fake_draft.has_ornament = true, false
    window:applyDraft()
    assertEqual(#applied_choices, 0)
    assertEqual(#saved_ornaments_ids, 0)
    assertEqual(#closed_widgets, 0)
    assertEqual(shown_widgets[1].title, "Select at least one ornament.")
end)

runTest("a changed custom profile is saved over itself and applied", function()
    local my_profile = { id = "custom_1", name = "Mine" }
    local window, applied_choices = openWindow(my_profile, { my_profile })
    fake_draft.is_modified = true
    is_saving_ornaments = true
    window:applyDraft()
    is_saving_ornaments = false
    assertEqual(saved_ornaments_ids[1], my_profile.id)
    assertEqual(applied_choices[1].profile_id, my_profile.id)
    assertEqual(#name_dialog_calls, 0)
end)

runTest("a changed built-in preset asks for a name and applies the new profile", function()
    local window, applied_choices = openWindow(CLASSIC)
    fake_draft.is_modified = true
    window:applyDraft()
    assertEqual(#applied_choices, 0)
    assertEqual(name_dialog_calls[1].title, "Save as profile")
    assertEqual(name_dialog_calls[1].name, "")
    name_dialog_calls[1].on_save("Mine")
    assertEqual(new_profile_names[1], "Mine")
    assertEqual(applied_choices[1].profile_id, NEW_PROFILE_ID)
end)

runTest("the title bar menu opens for the draft's profile, nil for off", function()
    local my_profile = { id = "custom_1", name = "Mine" }
    local window = openWindow(my_profile, { my_profile })
    window.title_bar.left_icon_tap_callback()
    assertEqual(menu_calls[1].profile, my_profile)
    assertEqual(menu_calls[1].settings_store, window.settings_store)
    window = openWindow(nil)
    window.title_bar.left_icon_tap_callback()
    assertEqual(menu_calls[1].profile, nil)
end)

runTest("holding a preset card opens the menu for that card", function()
    openWindow(CLASSIC)
    local my_profile = { id = "custom_1", name = "Mine" }
    created_presets_tabs[#created_presets_tabs].on_profile_hold(my_profile)
    assertEqual(menu_calls[1].profile, my_profile)
end)

runTest("deleting another profile keeps off chosen in the window and re-renders the book", function()
    local my_profile = { id = "custom_1", name = "Mine" }
    local window, _applied_choices, delete_counter = openWindow(CLASSIC, { my_profile })
    fake_draft:chooseProfile(nil)
    window:showProfileMenu(my_profile)
    window.settings_store.custom_profiles = {}
    menu_calls[1].on_delete()
    assertEqual(delete_counter.count, 1)
    assertEqual(fake_draft:getSourceProfileId(), OFF_PROFILE_ID)
    assertEqual(#window.ordered_profiles, 1)
end)

runTest("deleting another profile while a preset is chosen keeps that preset", function()
    local my_profile = { id = "custom_1", name = "Mine" }
    local window = openWindow(CLASSIC, { my_profile })
    window:showProfileMenu(my_profile)
    menu_calls[1].on_delete()
    assertEqual(fake_draft:getSourceProfileId(), CLASSIC.id)
end)

runTest("deleting the chosen profile turns the window's choice off", function()
    local my_profile = { id = "custom_1", name = "Mine" }
    local window = openWindow(my_profile, { my_profile })
    window:showProfileMenu(my_profile)
    window.settings_store.custom_profiles = {}
    menu_calls[1].on_delete()
    assertEqual(fake_draft:getSourceProfileId(), OFF_PROFILE_ID)
end)

runTest("a rename reloads the profiles shown on the cards", function()
    local my_profile = { id = "custom_1", name = "Mine" }
    local window = openWindow(nil, { my_profile })
    window:showProfileMenu(my_profile)
    window.settings_store.custom_profiles = { { id = "custom_1", name = "Ours" } }
    menu_calls[1].on_rename()
    assertEqual(window.profiles_by_id["custom_1"].name, "Ours")
    assertEqual(created_presets_tabs[#created_presets_tabs].ordered_profiles[1].name, "Ours")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
