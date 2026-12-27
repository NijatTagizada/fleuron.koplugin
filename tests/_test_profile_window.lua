-- Usage: cd into the plugin dir, then `lua tests/_test_profile_window.lua`.
local PROFILE = { id = "custom_1" }
local SAVED_PROFILE_ID = "custom_2"
local events = {}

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
    "ui/widget/verticalgroup", "fleuron/widgets/tab_row", "fleuron/widgets/button_row", "fleuron/widgets/separator_line",
}) do
    package.loaded[module_name] = stubWidgetClass()
end
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["ffi/blitbuffer"] = {}
local screen_size = { w = 600, h = 800 }
package.loaded["device"] = {
    screen = { getSize = function() return screen_size end },
    hasKeys = function() return false end,
}
package.loaded["ui/geometry"] = { new = function(_geometry_class, rectangle) return rectangle end }
package.loaded["ui/uimanager"] = {
    close = function() table.insert(events, "close") end,
    setDirty = function() end,
}
package.loaded["fleuron/screens/ui_metrics"] = { SEPARATOR_LINE_HEIGHT = 2 }
package.loaded["fleuron/core/active_choice"] = { resolve = function() return PROFILE, true end }
package.loaded["fleuron/core/profile_draft"] = { new = function(profile) return { source_profile = profile } end }
package.loaded["fleuron/screens/draft_saver"] = {
    saveDraft = function(_settings_store, _draft, is_for_all_books, on_saved)
        table.insert(events, "save " .. tostring(is_for_all_books))
        on_saved(SAVED_PROFILE_ID)
    end,
}
local ProfileWindow = dofile("fleuron/widgets/profile_window.lua")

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

-- A window with these tabs, by default two; built_tabs lists the options of every tab built.
local function openWindow(window_fields)
    events = {}
    local built_tabs = {}
    local window = ProfileWindow:extend(window_fields or { tab_titles = { "Gallery", "Layout" } })
    function window:buildTabContent()
        local tab_options = self:buildTabOptions{ tab_index = self.selected_tab_index }
        table.insert(built_tabs, tab_options)
        return tab_options
    end
    return window:new{
        on_apply = function(profile_id, is_for_all_books)
            table.insert(events, "apply " .. profile_id .. " " .. tostring(is_for_all_books))
        end,
    }, built_tabs
end

runTest("the first tab gets the book's profile as a draft, the scope and the height between the bars", function()
    local window, built_tabs = openWindow()
    assertEqual(built_tabs[1].tab_index, 1)
    assertEqual(built_tabs[1].draft.source_profile, PROFILE)
    assertEqual(built_tabs[1].is_for_all_books, true)
    assertEqual(built_tabs[1].width, 600)
    assertEqual(built_tabs[1].height, 646)
    assertEqual(built_tabs[1].show_parent, window)
end)

runTest("without tab titles there is no tab row and the content gets its height", function()
    local window, built_tabs = openWindow({})
    assertEqual(window.tab_row, nil)
    assertEqual(built_tabs[1].height, 696)
end)

runTest("another tab gets the same draft", function()
    local window, built_tabs = openWindow()
    window.tab_row.on_choose(2)
    assertEqual(built_tabs[2].tab_index, 2)
    assertEqual(built_tabs[2].draft, built_tabs[1].draft)
end)

runTest("a gallery follows the preview setting and keeps the category chosen while the window is open", function()
    local is_shown = false
    local window = openWindow()
    window.settings_store = { readIsGalleryPreviewShown = function() return is_shown end }
    local gallery_options = window:buildGalleryOptions()
    assertEqual(gallery_options.is_preview_shown, false)
    assertEqual(gallery_options.category_id, "all")
    is_shown = true
    gallery_options.on_category_change("floral")
    gallery_options = window:buildGalleryOptions()
    assertEqual(gallery_options.is_preview_shown, true)
    assertEqual(gallery_options.category_id, "floral")
end)

runTest("Apply closes the window, then applies the saved profile to the chosen scope", function()
    local window, built_tabs = openWindow()
    built_tabs[1].on_scope_change(false)
    window.action_bar.buttons[2].callback()
    assertEqual(table.concat(events, ", "), "save false, close, apply custom_2 false")
end)

runTest("Cancel only closes the window", function()
    openWindow().action_bar.buttons[1].callback()
    assertEqual(table.concat(events, ", "), "close")
end)

runTest("a new screen size rebuilds the tab and lets the other windows adapt too", function()
    local window, built_tabs = openWindow()
    screen_size = { w = 800, h = 600 }
    assertEqual(window:onScreenResize(), false)
    assertEqual(built_tabs[2].width, 800)
    assertEqual(built_tabs[2].height, 446)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
