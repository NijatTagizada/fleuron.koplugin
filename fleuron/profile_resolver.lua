-- Decides which profile's ornaments the open book shows.
--
-- Rules, in order:
-- 1. The book's own choice wins: a profile, or "off".
-- 2. Otherwise the all-books choice: a profile, or "off". Never chosen means off.
-- 3. A profile that no longer exists (a deleted custom profile) never fails: a book's deleted profile falls
--    back to the all-books choice, and a deleted all-books profile falls back to the default built-in preset.
local ProfileResolver = {}

ProfileResolver.OFF_PROFILE_ID = "off"

-- The profile's id, or OFF_PROFILE_ID for no profile.
function ProfileResolver.findProfileId(profile)
    if profile then
        return profile.id
    end
    return ProfileResolver.OFF_PROFILE_ID
end

-- An all-books choice that was never made counts as off.
function ProfileResolver.isAllBooksChoiceOff(all_books_profile_id)
    return all_books_profile_id == nil or all_books_profile_id == ProfileResolver.OFF_PROFILE_ID
end

-- True when the book shows the all-books choice: it has no choice of its own, or its profile was deleted.
function ProfileResolver.isBookFollowingAllBooks(book_profile_id, profiles_by_id)
    return book_profile_id ~= ProfileResolver.OFF_PROFILE_ID and not profiles_by_id[book_profile_id]
end

-- options: book_profile_id, all_books_profile_id, profiles_by_id, default_profile_id.
-- Returns the profile, or nil for no ornaments.
function ProfileResolver.resolveActiveProfile(options)
    local profiles_by_id = options.profiles_by_id or {}
    local book_profile_id = options.book_profile_id
    if not ProfileResolver.isBookFollowingAllBooks(book_profile_id, profiles_by_id) then
        return profiles_by_id[book_profile_id]
    end
    local all_books_profile_id = options.all_books_profile_id
    if ProfileResolver.isAllBooksChoiceOff(all_books_profile_id) then
        return nil
    end
    if profiles_by_id[all_books_profile_id] then
        return profiles_by_id[all_books_profile_id]
    end
    return profiles_by_id[options.default_profile_id]
end

return ProfileResolver
