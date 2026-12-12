-- Builds Fleuron's row in the reader's Typeset menu: the plugin name and the current choice,
-- e.g. "Fleuron: Classic · all books". Tapping it opens the settings window.
--
-- menu_actions: resolveActiveChoice() -> profile or nil, is_following_all_books (see ActiveChoice);
--               openSettingsWindow()
local ProfileCatalog = require("fleuron/core/profile_catalog")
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

-- Returns the plugin's menu item; menu_text is the plugin's name from _meta.lua.
function MainMenu.buildMenuItem(menu_text, menu_actions)
    return {
        text_func = function() return T(_("%1: %2"), menu_text, describeCurrentChoice(menu_actions)) end,
        sorting_hint = "typeset",
        callback = menu_actions.openSettingsWindow,
    }
end

return MainMenu
