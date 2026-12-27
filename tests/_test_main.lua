-- Usage: cd into the plugin dir, then `lua tests/_test_main.lua`.
-- Runs main.lua with the real fleuron/ modules against a fake reader.
package.loaded["logger"] = { dbg = function() end, info = function() end, warn = function() end, err = function() end }
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["ffi/util"] = { template = function(template_text, ...)
    local values = { ... }
    return (template_text:gsub("%%(%d)", function(number) return values[tonumber(number)] end))
end }
package.loaded["ui/event"] = { new = function(_event_class, handler_name) return { handler = handler_name } end }
package.loaded["libs/libkoreader-lfs"] = {
    attributes = function(path)
        local file = io.open(path, "rb")
        if not file then
            return nil
        end
        file:close()
        return "file"
    end,
    dir = function(folder) return io.popen('ls "' .. folder .. '"'):lines() end,
}
package.loaded["ffi/sha2"] = {
    bin_to_base64 = function(binary_string) return "PNG" .. #binary_string end,
    md5 = function(text) return "md5(" .. text .. ")" end,
}
local registered_actions = {}
package.loaded["dispatcher"] = {
    registerAction = function(_dispatcher, action_name, action) registered_actions[action_name] = action end,
}
local shown_widgets = {}
package.loaded["ui/uimanager"] = {
    nextTick = function(_uimanager, scheduled_function) scheduled_function() end,
    show = function(_uimanager, widget) table.insert(shown_widgets, widget) end,
}
package.loaded["fleuron/screens/corners_window"] = { new = function(_window_class, options) return options end }
package.loaded["fleuron/screens/frame_window"] = { new = function(_window_class, options) return options end }
package.loaded["fleuron/screens/ornaments_window"] = { new = function(_window_class, options) return options end }
package.loaded["fleuron/screens/profiles_window"] = { new = function(_window_class, options) return options end }
local about_dialog_plugins = {}
package.loaded["fleuron/screens/about_dialog"] = {
    show = function(plugin_info) table.insert(about_dialog_plugins, plugin_info) end,
}
local update_check_plugins = {}
package.loaded["fleuron/screens/update_flow"] = {
    checkForUpdates = function(plugin) table.insert(update_check_plugins, plugin) end,
}
local fake_screen = { night_mode = false }
package.loaded["device"] = { screen = fake_screen }
local created_folder_names = {}
local function stubCustomFolder(folder_name)
    return {
        createFolder = function() table.insert(created_folder_names, folder_name) end,
        findImagePath = function() return nil end,
    }
end
package.loaded["fleuron/core/custom_ornament_folder"] = {
    ORNAMENTS = stubCustomFolder("ornaments"),
    CORNERS = stubCustomFolder("corners"),
}
package.loaded["fleuron/core/night_ornament_image"] = {
    findPngBase64 = function(ornament_id) return "NIGHT_" .. ornament_id end,
}
local menu_icon_install_count = 0
package.loaded["util"] = { splitToChars = function(text) return { text } end }
package.loaded["ui/widget/menu"] = { getMenuText = function(item) return item.text end }
package.loaded["fleuron/screens/menu_icons"] = {
    ICON_FIELD = "fleuron_icon",
    install = function() menu_icon_install_count = menu_icon_install_count + 1 end,
}

local page_decoration_free_count = 0
package.loaded["fleuron/widgets/page_decoration"] = {
    new = function(_widget_class, widget)
        widget.free = function() page_decoration_free_count = page_decoration_free_count + 1 end
        widget.setProfile = function(_widget, profile) widget.profile = profile or {} end
        return widget
    end,
}

local WidgetContainer = {}
function WidgetContainer:extend(subclass)
    subclass.__index = subclass
    return setmetatable(subclass, { __index = self })
end
function WidgetContainer:new(instance)
    setmetatable(instance, self)
    if instance.init then
        instance:init()
    end
    return instance
end
package.loaded["ui/widget/container/widgetcontainer"] = WidgetContainer

local function buildFakeSettings()
    local stored_values = {}
    return {
        stored_values = stored_values,
        readSetting = function(_settings, key) return stored_values[key] end,
        saveSetting = function(_settings, key, value) stored_values[key] = value end,
        delSetting = function(_settings, key) stored_values[key] = nil end,
    }
end

G_reader_settings = buildFakeSettings()

local Fleuron = dofile("main.lua")
local BuiltinProfiles = require("fleuron/core/builtin_profiles")

local GLOBAL_SETTINGS_KEY = "fleuron"
local CLASSIC_PROFILE_ID = "classic"
local USER_TWEAK_CSS = "p {}"
local OFF_PROFILE_ID = require("fleuron/core/profile_resolver").OFF_PROFILE_ID
local PLUGIN_FULLNAME = "Fleuron"
local ORNAMENTS_ITEM_INDEX, FRAME_ITEM_INDEX, CORNERS_ITEM_INDEX, PROFILES_ITEM_INDEX = 1, 2, 3, 4
local SETTINGS_ITEM_INDEX, UPDATES_ITEM_INDEX, ABOUT_ITEM_INDEX = 5, 6, 7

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

-- A reader with one rolling book whose TOC has two chapters, each in its own file.
-- toc_scan_count counts first-word lookups: the slow part of finding chapters.
local function buildFakeUi(doc_settings)
    local fake_ui = {
        rolling = {},
        doc_settings = doc_settings,
        handled_events = {},
        registered_menus = 0,
        registered_view_modules = 0,
        toc_scan_count = 0,
        toc_entries = { { xpointer = "/body/DocFragment[2]" }, { xpointer = "/body/DocFragment[3]" } },
        styletweak = { getCssText = function() return USER_TWEAK_CSS end },
    }
    fake_ui.document = {
        configurable = { nightmode_images = 1 },
        getNextVisibleWordStart = function(_document, xpointer)
            if xpointer == fake_ui.toc_entries[1].xpointer then
                fake_ui.toc_scan_count = fake_ui.toc_scan_count + 1
            end
            return xpointer .. "/body/h2/text().0"
        end,
    }
    fake_ui.toc = {
        fillToc = function(toc_module) toc_module.toc = fake_ui.toc_entries end,
    }
    fake_ui.menu = { registerToMainMenu = function() fake_ui.registered_menus = fake_ui.registered_menus + 1 end }
    fake_ui.view = {
        registerViewModule = function()
            fake_ui.registered_view_modules = fake_ui.registered_view_modules + 1
        end,
    }
    fake_ui.handleEvent = function(_ui, event) table.insert(fake_ui.handled_events, event.handler) end
    return fake_ui
end

local function openBook(doc_settings)
    local fake_ui = buildFakeUi(doc_settings)
    local plugin = Fleuron:new{ ui = fake_ui }
    return plugin, fake_ui
end

local function hasOrnaments(fake_ui)
    return fake_ui.styletweak:getCssText():find("::before", 1, true) ~= nil
end

local function resetGlobalSettings()
    G_reader_settings = buildFakeSettings()
    fake_screen.night_mode = false
end

local function hasNightOrnaments(fake_ui)
    return fake_ui.styletweak:getCssText():find("NIGHT_", 1, true) ~= nil
end

-- A book with ornaments, already scanned and rendered.
local function openDecoratedBook()
    G_reader_settings:saveSetting(GLOBAL_SETTINGS_KEY, { all_books_profile_id = CLASSIC_PROFILE_ID })
    local plugin, fake_ui = openBook(buildFakeSettings())
    plugin:onReaderReady()
    return plugin, fake_ui
end

runTest("page-based documents are left alone", function()
    resetGlobalSettings()
    local fake_ui = buildFakeUi(buildFakeSettings())
    fake_ui.rolling = nil
    local plugin = Fleuron:new{ ui = fake_ui }
    plugin:onReaderReady()
    plugin:onCloseDocument()
    assertEqual(fake_ui.registered_menus, 0)
    assertEqual(fake_ui.registered_view_modules, 0)
    assertEqual(fake_ui.styletweak:getCssText(), USER_TWEAK_CSS)
    assertEqual(#fake_ui.handled_events, 0)
end)

runTest("fresh install shows no ornaments and does not scan the book", function()
    resetGlobalSettings()
    local plugin, fake_ui = openBook(buildFakeSettings())
    plugin:onReaderReady()
    assertEqual(fake_ui.registered_menus, 1)
    assertEqual(fake_ui.styletweak:getCssText(), USER_TWEAK_CSS)
    assertEqual(fake_ui.toc_scan_count, 0)
    assertEqual(#fake_ui.handled_events, 0)
end)

runTest("first open with a profile scans once and re-renders once", function()
    resetGlobalSettings()
    G_reader_settings:saveSetting(GLOBAL_SETTINGS_KEY, { all_books_profile_id = CLASSIC_PROFILE_ID })
    local doc_settings = buildFakeSettings()
    local plugin, fake_ui = openBook(doc_settings)
    assertEqual(hasOrnaments(fake_ui), false)
    plugin:onReaderReady()
    assertEqual(fake_ui.toc_scan_count, 1)
    assertEqual(#doc_settings.stored_values.fleuron_chapters, 2)
    assertEqual(#fake_ui.handled_events, 1)
    assertEqual(fake_ui.handled_events[1], "ApplyStyleSheet")
    assertEqual(hasOrnaments(fake_ui), true)
end)

runTest("reopening a scanned book has ornaments from the start and no re-render", function()
    resetGlobalSettings()
    G_reader_settings:saveSetting(GLOBAL_SETTINGS_KEY, { all_books_profile_id = CLASSIC_PROFILE_ID })
    local doc_settings = buildFakeSettings()
    openBook(doc_settings):onReaderReady()
    local reopened_plugin, reopened_ui = openBook(doc_settings)
    assertEqual(hasOrnaments(reopened_ui), true)
    reopened_plugin:onReaderReady()
    assertEqual(reopened_ui.toc_scan_count, 0)
    assertEqual(#reopened_ui.handled_events, 0)
end)

runTest("turning ornaments off for this book re-renders without them", function()
    resetGlobalSettings()
    G_reader_settings:saveSetting(GLOBAL_SETTINGS_KEY, { all_books_profile_id = CLASSIC_PROFILE_ID })
    local doc_settings = buildFakeSettings()
    local plugin, fake_ui = openBook(doc_settings)
    plugin:onReaderReady()
    plugin:applyChoice(OFF_PROFILE_ID, false)
    assertEqual(doc_settings.stored_values.fleuron_profile_id, OFF_PROFILE_ID)
    assertEqual(hasOrnaments(fake_ui), false)
    assertEqual(#fake_ui.handled_events, 2)
end)

runTest("choosing a profile for all books scans the book and shows ornaments", function()
    resetGlobalSettings()
    local plugin, fake_ui = openBook(buildFakeSettings())
    plugin:onReaderReady()
    plugin:applyChoice(CLASSIC_PROFILE_ID, true)
    assertEqual(G_reader_settings.stored_values[GLOBAL_SETTINGS_KEY].all_books_profile_id, CLASSIC_PROFILE_ID)
    assertEqual(fake_ui.toc_scan_count, 1)
    assertEqual(hasOrnaments(fake_ui), true)
end)

runTest("a changed TOC finds the chapters again and re-renders with them", function()
    resetGlobalSettings()
    G_reader_settings:saveSetting(GLOBAL_SETTINGS_KEY, { all_books_profile_id = CLASSIC_PROFILE_ID })
    local doc_settings = buildFakeSettings()
    local plugin, fake_ui = openBook(doc_settings)
    plugin:onReaderReady()
    table.insert(fake_ui.toc_entries, { xpointer = "/body/DocFragment[4]" })
    plugin:onTocReset()
    assertEqual(fake_ui.toc_scan_count, 2)
    assertEqual(#doc_settings.stored_values.fleuron_chapters, 3)
    assertEqual(#fake_ui.handled_events, 2)
end)

runTest("a TOC reset with the same TOC neither scans nor re-renders", function()
    resetGlobalSettings()
    G_reader_settings:saveSetting(GLOBAL_SETTINGS_KEY, { all_books_profile_id = CLASSIC_PROFILE_ID })
    local plugin, fake_ui = openBook(buildFakeSettings())
    plugin:onReaderReady()
    plugin:onTocReset()
    assertEqual(fake_ui.toc_scan_count, 1)
    assertEqual(#fake_ui.handled_events, 1)
end)

runTest("a TOC changed while the book was closed is found again on opening", function()
    resetGlobalSettings()
    G_reader_settings:saveSetting(GLOBAL_SETTINGS_KEY, { all_books_profile_id = CLASSIC_PROFILE_ID })
    local doc_settings = buildFakeSettings()
    openBook(doc_settings):onReaderReady()
    local reopened_plugin, reopened_ui = openBook(doc_settings)
    reopened_ui.toc_entries = { { xpointer = "/body/DocFragment[5]" } }
    reopened_plugin:onReaderReady()
    assertEqual(reopened_ui.toc_scan_count, 1)
    assertEqual(#doc_settings.stored_values.fleuron_chapters, 1)
    assertEqual(#reopened_ui.handled_events, 1)
end)

runTest("chapters saved without a TOC signature are found again once", function()
    resetGlobalSettings()
    G_reader_settings:saveSetting(GLOBAL_SETTINGS_KEY, { all_books_profile_id = CLASSIC_PROFILE_ID })
    local doc_settings = buildFakeSettings()
    openBook(doc_settings):onReaderReady()
    doc_settings:delSetting("fleuron_toc_signature")
    local reopened_plugin, reopened_ui = openBook(doc_settings)
    reopened_plugin:onReaderReady()
    reopened_plugin:onTocReset()
    assertEqual(reopened_ui.toc_scan_count, 1)
    assertEqual(#reopened_ui.handled_events, 0)
end)

runTest("a TOC reset with ornaments off does not scan", function()
    resetGlobalSettings()
    local plugin, fake_ui = openBook(buildFakeSettings())
    plugin:onTocReset()
    assertEqual(fake_ui.toc_scan_count, 0)
end)

runTest("turning night mode on re-renders with night images", function()
    resetGlobalSettings()
    local plugin, fake_ui = openDecoratedBook()
    assertEqual(hasNightOrnaments(fake_ui), false)
    fake_screen.night_mode = true
    plugin:onToggleNightMode()
    assertEqual(hasNightOrnaments(fake_ui), true)
    assertEqual(#fake_ui.handled_events, 2)
end)

runTest("turning night mode off re-renders with normal images", function()
    resetGlobalSettings()
    fake_screen.night_mode = true
    local plugin, fake_ui = openDecoratedBook()
    assertEqual(hasNightOrnaments(fake_ui), true)
    fake_screen.night_mode = false
    plugin:onSetNightMode(false)
    assertEqual(hasNightOrnaments(fake_ui), false)
    assertEqual(#fake_ui.handled_events, 2)
end)

runTest("turning Invert Images off in night mode re-renders with normal images", function()
    resetGlobalSettings()
    fake_screen.night_mode = true
    local plugin, fake_ui = openDecoratedBook()
    fake_ui.document.configurable.nightmode_images = 0
    plugin:onUpdatePos()
    assertEqual(hasNightOrnaments(fake_ui), false)
    assertEqual(#fake_ui.handled_events, 2)
    fake_ui.document.configurable.nightmode_images = 1
end)

runTest("night mode with Invert Images off keeps normal images and does not re-render", function()
    resetGlobalSettings()
    local plugin, fake_ui = openDecoratedBook()
    fake_ui.document.configurable.nightmode_images = 0
    fake_screen.night_mode = true
    plugin:onToggleNightMode()
    assertEqual(hasNightOrnaments(fake_ui), false)
    assertEqual(#fake_ui.handled_events, 1)
    fake_ui.document.configurable.nightmode_images = 1
end)

-- At init the reader holds KOReader's default "Invert Images" (on); the book's own value loads after it.
runTest("a book with Invert Images off opens in night mode with normal images and no re-render", function()
    resetGlobalSettings()
    G_reader_settings:saveSetting(GLOBAL_SETTINGS_KEY, { all_books_profile_id = CLASSIC_PROFILE_ID })
    local doc_settings = buildFakeSettings()
    openBook(doc_settings):onReaderReady()
    fake_screen.night_mode = true
    local fake_ui = buildFakeUi(doc_settings)
    local plugin = Fleuron:new{ ui = fake_ui }
    fake_ui.document.configurable.nightmode_images = 0
    assertEqual(hasNightOrnaments(fake_ui), false)
    plugin:onReaderReady()
    assertEqual(#fake_ui.handled_events, 0)
end)

runTest("an UpdatePos without a night change does not re-render", function()
    resetGlobalSettings()
    local plugin, fake_ui = openDecoratedBook()
    plugin:onUpdatePos()
    assertEqual(#fake_ui.handled_events, 1)
end)

-- Taps an entry of the plugin's submenu in the Typeset menu.
local function tapSubmenuItem(plugin, item_index)
    plugin.fullname = PLUGIN_FULLNAME
    local menu_items = {}
    plugin:addToMainMenu(menu_items)
    menu_items[Fleuron.name].sub_item_table[item_index].callback()
end

runTest("Ornaments opens the Ornaments window on the book's settings", function()
    resetGlobalSettings()
    local plugin = openBook(buildFakeSettings())
    tapSubmenuItem(plugin, ORNAMENTS_ITEM_INDEX)
    assertEqual(#shown_widgets, 1)
    assertEqual(shown_widgets[1].title, "Ornaments")
    assertEqual(shown_widgets[1].settings_store, plugin.settings_store)
end)

runTest("Frame opens the Frame window, and applying there shows the frame of the chosen profile", function()
    resetGlobalSettings()
    local plugin = openBook(buildFakeSettings())
    tapSubmenuItem(plugin, FRAME_ITEM_INDEX)
    local window = shown_widgets[#shown_widgets]
    assertEqual(window.title, "Frame")
    assertEqual(window.settings_store, plugin.settings_store)
    plugin.settings_store:saveCustomProfiles({ { id = "custom_1", name = "Framed", frame = { frame_id = "cf_13" } } })
    window.on_apply("custom_1", false)
    assertEqual(plugin.page_decoration.profile.frame.frame_id, "cf_13")
end)

runTest("Corners opens the Corners window, and applying there shows the corners of the chosen profile", function()
    resetGlobalSettings()
    local plugin = openBook(buildFakeSettings())
    tapSubmenuItem(plugin, CORNERS_ITEM_INDEX)
    local window = shown_widgets[#shown_widgets]
    assertEqual(window.title, "Corners")
    local corners = { top_left = { corner_id = "rc_01" } }
    plugin.settings_store:saveCustomProfiles({ { id = "custom_1", name = "Corners", corners = corners } })
    window.on_apply("custom_1", false)
    assertEqual(plugin.page_decoration.profile.corners, corners)
end)

runTest("each window has a gesture action that opens it", function()
    resetGlobalSettings()
    Fleuron.fullname = PLUGIN_FULLNAME
    local plugin = openBook(buildFakeSettings())
    for action_id, texts in pairs({
        fleuron_profiles = { action_title = PLUGIN_FULLNAME .. ": Profiles", window_title = "Profiles" },
        fleuron_settings = { action_title = PLUGIN_FULLNAME .. ": Ornaments", window_title = "Ornaments" },
        fleuron_frame = { action_title = PLUGIN_FULLNAME .. ": Frame", window_title = "Frame" },
        fleuron_corners = { action_title = PLUGIN_FULLNAME .. ": Corners", window_title = "Corners" },
    }) do
        local action = registered_actions[action_id]
        assertEqual(action.title, texts.action_title)
        assertEqual(action.general, true, action_id)
        assertEqual(action.rolling, true, action_id)
        local shown_count_before = #shown_widgets
        assertEqual(plugin["on" .. action.event](plugin), true, action_id)
        assertEqual(#shown_widgets, shown_count_before + 1, action_id)
        assertEqual(shown_widgets[#shown_widgets].title, texts.window_title)
        assertEqual(shown_widgets[#shown_widgets].settings_store, plugin.settings_store)
    end
end)

runTest("applying a choice from the window saves it and re-renders once", function()
    resetGlobalSettings()
    G_reader_settings:saveSetting(GLOBAL_SETTINGS_KEY, { all_books_profile_id = CLASSIC_PROFILE_ID })
    local doc_settings = buildFakeSettings()
    local plugin, fake_ui = openBook(doc_settings)
    plugin:onReaderReady()
    tapSubmenuItem(plugin, PROFILES_ITEM_INDEX)
    shown_widgets[#shown_widgets].on_apply(OFF_PROFILE_ID, false)
    assertEqual(doc_settings.stored_values.fleuron_profile_id, OFF_PROFILE_ID)
    assertEqual(hasOrnaments(fake_ui), false)
    assertEqual(#fake_ui.handled_events, 2)
end)

runTest("deleting the book's profile from the window re-renders without it", function()
    resetGlobalSettings()
    local custom_profile = { id = "custom_1", name = "Mine", headpiece = BuiltinProfiles.PROFILES[1].headpiece }
    G_reader_settings:saveSetting(GLOBAL_SETTINGS_KEY, { custom_profiles = { custom_profile } })
    local doc_settings = buildFakeSettings()
    doc_settings:saveSetting("fleuron_profile_id", custom_profile.id)
    local plugin, fake_ui = openBook(doc_settings)
    plugin:onReaderReady()
    assertEqual(hasOrnaments(fake_ui), true)
    local event_count = #fake_ui.handled_events
    tapSubmenuItem(plugin, PROFILES_ITEM_INDEX)
    plugin.settings_store:saveCustomProfiles({})
    shown_widgets[#shown_widgets].on_profile_delete()
    assertEqual(hasOrnaments(fake_ui), false)
    assertEqual(#fake_ui.handled_events, event_count + 1)
end)

runTest("About shows the plugin's own name, version and description", function()
    resetGlobalSettings()
    local plugin = openBook(buildFakeSettings())
    tapSubmenuItem(plugin, ABOUT_ITEM_INDEX)
    assertEqual(about_dialog_plugins[#about_dialog_plugins], plugin)
end)

runTest("Check for updates checks for this plugin", function()
    resetGlobalSettings()
    local plugin = openBook(buildFakeSettings())
    tapSubmenuItem(plugin, UPDATES_ITEM_INDEX)
    assertEqual(update_check_plugins[#update_check_plugins], plugin)
end)

runTest("the gallery preview checkbox under Settings is saved in the global settings", function()
    resetGlobalSettings()
    local plugin = openBook(buildFakeSettings())
    plugin.fullname = PLUGIN_FULLNAME
    local menu_items = {}
    plugin:addToMainMenu(menu_items)
    local preview_item = menu_items[Fleuron.name].sub_item_table[SETTINGS_ITEM_INDEX].sub_item_table[1]
    assertEqual(preview_item.checked_func(), true)
    preview_item.callback()
    assertEqual(G_reader_settings.stored_values[GLOBAL_SETTINGS_KEY].is_gallery_preview_shown, false)
    assertEqual(preview_item.checked_func(), false)
end)

runTest("menu icons are installed when a book opens", function()
    local install_count_before = menu_icon_install_count
    openBook(buildFakeSettings())
    assertEqual(menu_icon_install_count, install_count_before + 1)
end)

runTest("the folders for the user's own ornaments and corners are made when a book opens", function()
    created_folder_names = {}
    openBook(buildFakeSettings())
    assertEqual(table.concat(created_folder_names, " "), "ornaments corners")
end)

runTest("the page decoration is registered when a book opens and freed when it closes", function()
    local free_count_before = page_decoration_free_count
    local plugin, fake_ui = openBook(buildFakeSettings())
    assertEqual(fake_ui.registered_view_modules, 1)
    plugin:onCloseDocument()
    assertEqual(page_decoration_free_count, free_count_before + 1)
end)

runTest("a profile with only a page frame does not scan the book; adding an ornament does", function()
    resetGlobalSettings()
    local framed_profile = { id = "custom_1", name = "Framed", frame = { frame_id = "rf_19" } }
    G_reader_settings:saveSetting(GLOBAL_SETTINGS_KEY, {
        custom_profiles = { framed_profile },
        all_books_profile_id = framed_profile.id,
    })
    local plugin, fake_ui = openBook(buildFakeSettings())
    plugin:onReaderReady()
    assertEqual(fake_ui.toc_scan_count, 0)
    assertEqual(#fake_ui.handled_events, 0)
    framed_profile.headpiece = BuiltinProfiles.PROFILES[1].headpiece
    plugin:applyChoice(framed_profile.id, true)
    assertEqual(fake_ui.toc_scan_count, 1)
    assertEqual(hasOrnaments(fake_ui), true)
end)

runTest("the page frame follows the book's profile", function()
    resetGlobalSettings()
    local framed_profile = { id = "custom_1", name = "Framed", frame = { frame_id = "rf_19", size_percent = 80 } }
    G_reader_settings:saveSetting(GLOBAL_SETTINGS_KEY, { custom_profiles = { framed_profile } })
    local doc_settings = buildFakeSettings()
    local plugin = openBook(doc_settings)
    assertEqual(plugin.page_decoration.profile.frame, nil, "no profile:")
    plugin:applyChoice(framed_profile.id, false)
    assertEqual(plugin.page_decoration.profile.frame.frame_id, "rf_19")
    assertEqual(plugin.page_decoration.profile.frame.size_percent, 80)
    assertEqual(openBook(doc_settings).page_decoration.profile.frame.frame_id, "rf_19", "reopened:")
    plugin:applyChoice(CLASSIC_PROFILE_ID, false)
    assertEqual(plugin.page_decoration.profile.frame, nil, "profile without a frame:")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
