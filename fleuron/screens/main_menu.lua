-- Builds Fleuron's row in the reader's Typeset menu: the plugin name and the current choice,
-- e.g. "Fleuron: Classic · all books". Tapping it opens a submenu: Ornaments, Frame, Corners, Profiles, Settings,
-- Check for updates, About.
--
-- menu_actions: resolveActiveChoice() -> profile or nil, is_following_all_books (see ActiveChoice);
--               openOrnamentsWindow(); openFrameWindow(); openCornersWindow(); openProfilesWindow();
--               isGalleryPreviewShown(); saveIsGalleryPreviewShown(is_shown); checkForUpdates(); openAboutDialog()
local ProfileCatalog = require("fleuron/core/profile_catalog")
local MenuIcons = require("fleuron/screens/menu_icons")
local UiTexts = require("fleuron/screens/ui_texts")
local Menu = require("ui/widget/menu")
local util = require("util")
local _ = require("fleuron_i18n").gettext
local T = require("ffi/util").template

local MainMenu = {}

local MAXIMUM_NAME_LENGTH = 24

-- KOReader cuts the end of a long row, which would hide what the choice is for.
local function shortenName(profile_name)
    local characters = util.splitToChars(profile_name)
    if #characters <= MAXIMUM_NAME_LENGTH then
        return profile_name
    end
    return table.concat(characters, "", 1, MAXIMUM_NAME_LENGTH - 1) .. "…"
end

-- The profile this book really uses and where the choice comes from, e.g. "Off · this book".
local function describeCurrentChoice(menu_actions)
    local profile, is_following_all_books = menu_actions.resolveActiveChoice()
    local profile_name = shortenName(ProfileCatalog.findDisplayName(profile))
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

-- The text with KOReader's own submenu arrow (on the side its text direction puts it), as Settings gets it.
local function addSubmenuArrow(text)
    return Menu.getMenuText{ text = text, sub_item_table = {} }
end

-- Plugin-wide preferences, each a checkbox row; a tap keeps the menu open and shows the new state.
local function buildSettingsItems(menu_actions)
    return {
        {
            text = _("Show preview in Gallery"),
            checked_func = menu_actions.isGalleryPreviewShown,
            callback = function()
                menu_actions.saveIsGalleryPreviewShown(not menu_actions.isGalleryPreviewShown())
            end,
        },
    }
end

-- Returns the plugin's menu item; menu_text is the plugin's name from _meta.lua.
function MainMenu.buildMenuItem(menu_text, menu_actions)
    local settings_item = buildSubmenuItem(_("Settings"), "settings")
    settings_item.sub_item_table = buildSettingsItems(menu_actions)
    return {
        text_func = function() return T(UiTexts.NAME_WITH_DETAIL, menu_text, describeCurrentChoice(menu_actions)) end,
        sorting_hint = "typeset",
        sub_item_table = {
            buildSubmenuItem(addSubmenuArrow(UiTexts.ORNAMENTS), "ornaments", menu_actions.openOrnamentsWindow),
            buildSubmenuItem(addSubmenuArrow(UiTexts.FRAME), "frame", menu_actions.openFrameWindow),
            buildSubmenuItem(addSubmenuArrow(UiTexts.CORNERS), "corners", menu_actions.openCornersWindow),
            buildSubmenuItem(addSubmenuArrow(UiTexts.PROFILES), "profiles", menu_actions.openProfilesWindow),
            settings_item,
            buildSubmenuItem(_("Check for updates"), "check_for_updates", menu_actions.checkForUpdates),
            buildSubmenuItem(_("About"), "about", menu_actions.openAboutDialog),
        },
    }
end

return MainMenu
