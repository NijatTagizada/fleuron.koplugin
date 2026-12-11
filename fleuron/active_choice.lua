-- Works out from the saved choices which profile the open book really shows (ProfileResolver's rules, with the
-- built-in default for a deleted all-books profile) and whether that comes from the all-books choice.
local BuiltinProfiles = require("fleuron/builtin_profiles")
local ProfileCatalog = require("fleuron/profile_catalog")
local ProfileResolver = require("fleuron/profile_resolver")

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

return ActiveChoice
