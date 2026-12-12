-- The open book's choice of profile: works out from the saved choices which profile it really shows
-- (ProfileResolver's rules, with the built-in default for a deleted all-books profile) and whether that comes from
-- the all-books choice, and saves a new choice.
local BuiltinProfiles = require("fleuron/core/builtin_profiles")
local ProfileCatalog = require("fleuron/core/profile_catalog")
local ProfileResolver = require("fleuron/core/profile_resolver")

local ActiveChoice = {}

-- Returns the profile (nil for no ornaments) and true when the book follows the all-books choice.
function ActiveChoice.resolve(settings_store)
    local _ordered_profiles, profiles_by_id = ProfileCatalog.collectProfiles(settings_store:readCustomProfiles())
    local book_profile_id = settings_store:readBookProfileId()
    local profile = ProfileResolver.resolveActiveProfile({
        book_profile_id = book_profile_id,
        all_books_profile_id = settings_store:readAllBooksProfileId(),
        profiles_by_id = profiles_by_id,
        default_profile_id = BuiltinProfiles.DEFAULT_PROFILE_ID,
    })
    return profile, ProfileResolver.isBookFollowingAllBooks(book_profile_id, profiles_by_id)
end

-- A choice for all books also drops the book's own choice, so the open book shows it too.
function ActiveChoice.save(settings_store, profile_id, is_for_all_books)
    if is_for_all_books then
        settings_store:saveAllBooksProfileId(profile_id)
        settings_store:saveBookProfileId(nil)
    else
        settings_store:saveBookProfileId(profile_id)
    end
end

return ActiveChoice
