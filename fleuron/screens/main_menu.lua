-- Builds Fleuron's row in the reader's Typeset menu: the plugin name and the current choice,
-- e.g. "Fleuron: Classic · all books". Tapping it opens a submenu: Presets, Check for updates, About.
--
-- menu_actions: resolveActiveChoice() -> profile or nil, is_following_all_books (see ActiveChoice);
--               openSettingsWindow(); checkForUpdates(); openAboutDialog()
local ProfileCatalog = require("fleuron/core/profile_catalog")
local MenuIcons = require("fleuron/screens/menu_icons")
local UiTexts = require("fleuron/screens/ui_texts")
local _ = require("fleuron_i18n").gettext
local T = require("ffi/util").template

local MainMenu = {}

-- The profile this book really uses and where the choice comes from, e.g. "Off · this book".
local function describeCurrentChoice(menu_actions)
    local profile, is_following_all_books = menu_actions.resolveActiveChoice()
    local profile_name = ProfileCatalog.findDisplayName(profile)
    if is_following_all_books then
        return T(_("%1 · all books"), profile_name)
    end
    return T(_("%1 · this book"), profile_name)
end

local function buildSubmenuItem(text, icon_name, callback)
    return {
        text = text,
        [MenuIcons.ICON_FIELD] = icon_name,
        callback = callback,
    }
end

-- Returns the plugin's menu item; menu_text is the plugin's name from _meta.lua.
function MainMenu.buildMenuItem(menu_text, menu_actions)
    return {
        text_func = function() return T(_("%1: %2"), menu_text, describeCurrentChoice(menu_actions)) end,
        sorting_hint = "typeset",
        sub_item_table = {
            buildSubmenuItem(UiTexts.PRESETS, "presets", menu_actions.openSettingsWindow),
            buildSubmenuItem(_("Check for updates"), "check_for_updates", menu_actions.checkForUpdates),
            buildSubmenuItem(_("About"), "about", menu_actions.openAboutDialog),
        },
    }
end

return MainMenu
