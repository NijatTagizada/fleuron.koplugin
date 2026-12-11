-- Builds Fleuron's row in the reader's Typeset menu: the plugin name and the current choice,
-- e.g. "Fleuron: Classic · all books". Tapping it opens the settings window.
-- A deleted profile is shown as what is actually used instead (see ProfileResolver).
--
-- menu_actions: collectProfiles() -> ordered_profiles, profiles_by_id; readAllBooksProfileId();
--               readBookProfileId(); openSettingsWindow()
local ProfileResolver = require("fleuron/profile_resolver")
local BuiltinProfiles = require("fleuron/builtin_profiles")
local _ = require("fleuron_i18n").gettext
local T = require("ffi/util").template

local MainMenu = {}

-- The profile this book really uses and where the choice comes from, e.g. "Off · this book".
local function describeCurrentChoice(menu_actions)
    local _ordered_profiles, profiles_by_id = menu_actions.collectProfiles()
    local book_profile_id = menu_actions.readBookProfileId()
    local profile = ProfileResolver.resolveActiveProfile({
        book_profile_id = book_profile_id,
        all_books_profile_id = menu_actions.readAllBooksProfileId(),
        profiles_by_id = profiles_by_id,
        default_profile_id = BuiltinProfiles.DEFAULT_PROFILE_ID,
    })
    local profile_name = profile and profile.name or _("Off")
    if ProfileResolver.isBookFollowingAllBooks(book_profile_id, profiles_by_id) then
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
