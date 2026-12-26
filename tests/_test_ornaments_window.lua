-- Usage: cd into the plugin dir, then `lua tests/_test_ornaments_window.lua`.
-- Checks the window's tabs and profile menu with KOReader widgets, the tabs and Apply's saving stubbed.
local OFF_PROFILE_ID = "off"
local CLASSIC = { id = "classic", name = "Classic" }
local menu_calls, created_presets_tabs = {}, {}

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
    "ui/widget/verticalgroup",
    "fleuron/screens/gallery_tab", "fleuron/screens/layout_tab", "fleuron/widgets/tab_row",
    "fleuron/widgets/button_row", "fleuron/widgets/separator_line",
}) do
    package.loaded[module_name] = stubWidgetClass()
end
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
    setDirty = function() end,
}
package.loaded["fleuron/core/builtin_profiles"] = { PROFILES = { CLASSIC } }
package.loaded["fleuron/core/ornament_role"] = { HEADPIECE = "headpiece" }
package.loaded["fleuron/core/ornament_categories"] = { ALL = "all" }
package.loaded["fleuron/screens/draft_saver"] = {}
package.loaded["fleuron/screens/profile_menu"] = {
    show = function(settings_store, profile, on_rename, on_delete)
        table.insert(menu_calls, { settings_store = settings_store, profile = profile, on_rename = on_rename,
            on_delete = on_delete })
    end,
}
package.loaded["fleuron/screens/ui_metrics"] = { CONTENT_PADDING = 10, SEPARATOR_LINE_HEIGHT = 2 }
package.loaded["fleuron/screens/ui_texts"] = { CANCEL = "Cancel" }

-- The draft the window makes.
local fake_draft
package.loaded["fleuron/core/profile_draft"] = {
    new = function(profile)
        fake_draft = { source_profile_id = profile and profile.id or OFF_PROFILE_ID }
        function fake_draft:getSourceProfileId() return self.source_profile_id end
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
local OrnamentsWindow = dofile("fleuron/screens/ornaments_window.lua")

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
-- Returns the window and a counter of on_profile_delete calls.
local function openWindow(profile, custom_profiles)
    menu_calls, created_presets_tabs = {}, {}
    active_profile, is_following_all_books = profile, true
    local settings_store = { custom_profiles = custom_profiles or {}, is_gallery_preview_shown = true }
    function settings_store:readCustomProfiles() return self.custom_profiles end
    function settings_store:readIsGalleryPreviewShown() return self.is_gallery_preview_shown end
    local delete_counter = { count = 0 }
    local window = OrnamentsWindow:new{
        title = "Fleuron",
        settings_store = settings_store,
        on_profile_delete = function() delete_counter.count = delete_counter.count + 1 end,
    }
    return window, delete_counter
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
    local window, delete_counter = openWindow(CLASSIC, { my_profile })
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
