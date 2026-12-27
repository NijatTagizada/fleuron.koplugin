-- Usage: cd into the plugin dir, then `lua tests/_test_profiles_window.lua`.
-- Checks the profile menu's effect on the window, with KOReader widgets, the tab and Apply's saving stubbed.
local OFF_PROFILE_ID = "off"
local CLASSIC = { id = "classic", name = "Classic" }
local menu_calls, created_tabs = {}, {}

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
    "fleuron/widgets/tab_row",
    "fleuron/widgets/button_row", "fleuron/widgets/separator_line",
}) do
    package.loaded[module_name] = stubWidgetClass()
end
package.loaded["fleuron/screens/profiles_tab"] = {
    new = function(_tab_class, options)
        table.insert(created_tabs, options)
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
package.loaded["fleuron/screens/draft_saver"] = {}
package.loaded["fleuron/screens/profile_menu"] = {
    show = function(settings_store, profile, menu_callbacks)
        table.insert(menu_calls, { settings_store = settings_store, profile = profile,
            on_rename = menu_callbacks.on_rename,
            on_duplicate = menu_callbacks.on_duplicate, on_delete = menu_callbacks.on_delete })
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
local ProfilesWindow = dofile("fleuron/screens/profiles_window.lua")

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
    menu_calls, created_tabs = {}, {}
    active_profile, is_following_all_books = profile, true
    local settings_store = { custom_profiles = custom_profiles or {} }
    function settings_store:readCustomProfiles() return self.custom_profiles end
    local delete_counter = { count = 0 }
    local window = ProfilesWindow:new{
        title = "Profiles",
        settings_store = settings_store,
        on_profile_delete = function() delete_counter.count = delete_counter.count + 1 end,
    }
    return window, delete_counter
end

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

runTest("holding a card opens the menu for that card", function()
    openWindow(CLASSIC)
    local my_profile = { id = "custom_1", name = "Mine" }
    created_tabs[#created_tabs].on_profile_hold(my_profile)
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

-- Deletes the chosen profile while the book then shows remaining_profile (nil for off) from the all-books choice.
local function deleteChosenProfile(remaining_profile)
    local my_profile = { id = "custom_1", name = "Mine" }
    local window = openWindow(my_profile, { my_profile })
    window.is_for_all_books = false
    created_tabs[#created_tabs].page_number = 2
    window:showProfileMenu(my_profile)
    window.settings_store.custom_profiles = {}
    active_profile, is_following_all_books = remaining_profile, true
    menu_calls[1].on_delete()
    return created_tabs[#created_tabs]
end

runTest("deleting the chosen profile chooses what the book shows then, on that profile's page", function()
    local shown_tab = deleteChosenProfile(CLASSIC)
    assertEqual(shown_tab.draft:getSourceProfileId(), CLASSIC.id)
    assertEqual(shown_tab.is_for_all_books, true)
    assertEqual(shown_tab.page_number, nil)
    assertEqual(deleteChosenProfile(nil).draft:getSourceProfileId(), OFF_PROFILE_ID)
end)

runTest("a rename or deleting another profile stays on the page shown, until the window is laid out again", function()
    local my_profile = { id = "custom_1", name = "Mine" }
    for _index, callback_name in ipairs({ "on_rename", "on_delete" }) do
        local window = openWindow(CLASSIC, { my_profile })
        created_tabs[#created_tabs].page_number = 2
        window:showProfileMenu(my_profile)
        menu_calls[1][callback_name]()
        assertEqual(created_tabs[#created_tabs].page_number, 2, callback_name)
        window:buildLayout()
        assertEqual(created_tabs[#created_tabs].page_number, nil, callback_name)
    end
end)

runTest("a rename reloads the profiles shown on the cards", function()
    local my_profile = { id = "custom_1", name = "Mine" }
    local window = openWindow(nil, { my_profile })
    window:showProfileMenu(my_profile)
    window.settings_store.custom_profiles = { { id = "custom_1", name = "Ours" } }
    menu_calls[1].on_rename()
    assertEqual(window.profiles_by_id["custom_1"].name, "Ours")
    assertEqual(created_tabs[#created_tabs].ordered_profiles[1].name, "Ours")
end)

runTest("a duplicate is on the cards and becomes the window's choice", function()
    local my_profile = { id = "custom_1", name = "Mine" }
    local window = openWindow(CLASSIC, { my_profile })
    window:showProfileMenu(my_profile)
    window.settings_store.custom_profiles = { my_profile, { id = "custom_2", name = "Second" } }
    menu_calls[1].on_duplicate("custom_2")
    assertEqual(fake_draft:getSourceProfileId(), "custom_2")
    assertEqual(created_tabs[#created_tabs].ordered_profiles[1].name, "Second")
    assertEqual(created_tabs[#created_tabs].page_number, nil)
end)

runTest("the window has no tabs", function()
    assertEqual(openWindow(CLASSIC).tab_row, nil)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
