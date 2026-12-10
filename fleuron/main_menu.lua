-- Builds the Fleuron entry of the reader's Typeset menu.
--
-- Two rows, each saying which books it affects and showing the current choice:
--   "All books: <choice>"  -> Off, then every profile
--   "This book: <choice>"  -> Same as all books (<all-books choice>), Off, then every profile
-- A deleted profile is shown as what is actually used instead (see ProfileResolver).
--
-- menu_actions: collectProfiles() -> ordered_profiles, profiles_by_id; readAllBooksProfileId();
--               readBookProfileId(); chooseAllBooksProfile(profile_id); chooseBookProfile(profile_id or nil)
local ProfileResolver = require("fleuron/profile_resolver")
local BuiltinProfiles = require("fleuron/builtin_profiles")
local _ = require("fleuron_i18n").gettext
local T = require("ffi/util").template

local OFF_PROFILE_ID = ProfileResolver.OFF_PROFILE_ID

local MainMenu = {}

-- Name of the profile the all-books choice really uses.
local function describeAllBooksChoice(all_books_profile_id, profiles_by_id)
    if all_books_profile_id == nil or all_books_profile_id == OFF_PROFILE_ID then
        return _("Off")
    end
    local profile = profiles_by_id[all_books_profile_id] or profiles_by_id[BuiltinProfiles.DEFAULT_PROFILE_ID]
    return profile and profile.name or _("Off")
end

-- True when the book follows the all-books choice, also when its own profile was deleted.
local function isSameAsAllBooks(book_profile_id, profiles_by_id)
    return book_profile_id == nil or (book_profile_id ~= OFF_PROFILE_ID and not profiles_by_id[book_profile_id])
end

local function buildAllBooksItems(menu_actions)
    local ordered_profiles = menu_actions.collectProfiles()
    local items = {
        {
            text = _("Off"),
            radio = true,
            checked_func = function()
                local all_books_profile_id = menu_actions.readAllBooksProfileId()
                return all_books_profile_id == nil or all_books_profile_id == OFF_PROFILE_ID
            end,
            callback = function() menu_actions.chooseAllBooksProfile(OFF_PROFILE_ID) end,
            separator = true,
        },
    }
    for _index, profile in ipairs(ordered_profiles) do
        table.insert(items, {
            text = profile.name,
            radio = true,
            checked_func = function() return menu_actions.readAllBooksProfileId() == profile.id end,
            callback = function() menu_actions.chooseAllBooksProfile(profile.id) end,
        })
    end
    return items
end

local function buildBookItems(menu_actions)
    local ordered_profiles, profiles_by_id = menu_actions.collectProfiles()
    local items = {
        {
            text_func = function()
                return T(_("Same as all books (%1)"),
                    describeAllBooksChoice(menu_actions.readAllBooksProfileId(), profiles_by_id))
            end,
            radio = true,
            checked_func = function() return isSameAsAllBooks(menu_actions.readBookProfileId(), profiles_by_id) end,
            callback = function() menu_actions.chooseBookProfile(nil) end,
        },
        {
            text = _("Off"),
            radio = true,
            checked_func = function() return menu_actions.readBookProfileId() == OFF_PROFILE_ID end,
            callback = function() menu_actions.chooseBookProfile(OFF_PROFILE_ID) end,
            separator = true,
        },
    }
    for _index, profile in ipairs(ordered_profiles) do
        table.insert(items, {
            text = profile.name,
            radio = true,
            checked_func = function() return menu_actions.readBookProfileId() == profile.id end,
            callback = function() menu_actions.chooseBookProfile(profile.id) end,
        })
    end
    return items
end

-- Returns the menu item to put into the main menu as menu_items.fleuron.
function MainMenu.buildMenuItem(menu_actions)
    return {
        text = _("Fleuron"),
        sorting_hint = "typeset",
        sub_item_table = {
            {
                text_func = function()
                    local _ordered_profiles, profiles_by_id = menu_actions.collectProfiles()
                    return T(_("All books: %1"),
                        describeAllBooksChoice(menu_actions.readAllBooksProfileId(), profiles_by_id))
                end,
                sub_item_table = buildAllBooksItems(menu_actions),
            },
            {
                text_func = function()
                    local _ordered_profiles, profiles_by_id = menu_actions.collectProfiles()
                    local book_profile_id = menu_actions.readBookProfileId()
                    if isSameAsAllBooks(book_profile_id, profiles_by_id) then
                        return T(_("This book: same as all books (%1)"),
                            describeAllBooksChoice(menu_actions.readAllBooksProfileId(), profiles_by_id))
                    end
                    if book_profile_id == OFF_PROFILE_ID then
                        return T(_("This book: %1"), _("Off"))
                    end
                    return T(_("This book: %1"), profiles_by_id[book_profile_id].name)
                end,
                sub_item_table = buildBookItems(menu_actions),
            },
        },
    }
end

return MainMenu
