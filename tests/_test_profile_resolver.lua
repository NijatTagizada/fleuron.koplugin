-- Usage: cd into the plugin dir, then `lua tests/_test_profile_resolver.lua`.
local ProfileResolver = dofile("fleuron/core/profile_resolver.lua")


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

local CLASSIC_ID, MODERN_ID, MY_PROFILE_ID = "classic", "modern", "my_profile"
local DELETED_PROFILE_ID = "deleted_profile"
local OFF_PROFILE_ID = ProfileResolver.OFF_PROFILE_ID
local CLASSIC = { name = "Classic" }
local MODERN = { name = "Modern" }
local MY_PROFILE = { name = "My profile" }
local PROFILES_BY_ID = { [CLASSIC_ID] = CLASSIC, [MODERN_ID] = MODERN, [MY_PROFILE_ID] = MY_PROFILE }

local function resolve(book_profile_id, all_books_profile_id)
    return ProfileResolver.resolveActiveProfile({
        book_profile_id = book_profile_id,
        all_books_profile_id = all_books_profile_id,
        profiles_by_id = PROFILES_BY_ID,
        default_profile_id = CLASSIC_ID,
    })
end

runTest("never chosen anything shows no ornaments", function()
    assertEqual(resolve(nil, nil), nil)
end)

runTest("book without its own choice follows all books", function()
    assertEqual(resolve(nil, MODERN_ID), MODERN)
    assertEqual(resolve(nil, OFF_PROFILE_ID), nil)
end)

runTest("book choice wins over all books", function()
    assertEqual(resolve(MY_PROFILE_ID, MODERN_ID), MY_PROFILE)
    assertEqual(resolve(MODERN_ID, OFF_PROFILE_ID), MODERN)
    assertEqual(resolve(OFF_PROFILE_ID, MODERN_ID), nil)
end)

runTest("deleted book profile falls back to the all books choice", function()
    assertEqual(resolve(DELETED_PROFILE_ID, MODERN_ID), MODERN)
    assertEqual(resolve(DELETED_PROFILE_ID, OFF_PROFILE_ID), nil)
    assertEqual(resolve(DELETED_PROFILE_ID, nil), nil)
end)

runTest("deleted all books profile falls back to the default preset", function()
    assertEqual(resolve(nil, DELETED_PROFILE_ID), CLASSIC)
    assertEqual(resolve(DELETED_PROFILE_ID, "also_deleted"), CLASSIC)
end)

runTest("missing default preset gives no ornaments instead of an error", function()
    assertEqual(ProfileResolver.resolveActiveProfile({ all_books_profile_id = DELETED_PROFILE_ID }), nil)
end)

runTest("all-books choice is off when never made or set to off", function()
    assertEqual(ProfileResolver.isAllBooksChoiceOff(nil), true)
    assertEqual(ProfileResolver.isAllBooksChoiceOff(OFF_PROFILE_ID), true)
    assertEqual(ProfileResolver.isAllBooksChoiceOff(CLASSIC_ID), false)
end)

runTest("book follows all books without its own choice or with a deleted profile", function()
    assertEqual(ProfileResolver.isBookFollowingAllBooks(nil, PROFILES_BY_ID), true)
    assertEqual(ProfileResolver.isBookFollowingAllBooks(DELETED_PROFILE_ID, PROFILES_BY_ID), true)
    assertEqual(ProfileResolver.isBookFollowingAllBooks(OFF_PROFILE_ID, PROFILES_BY_ID), false)
    assertEqual(ProfileResolver.isBookFollowingAllBooks(MODERN_ID, PROFILES_BY_ID), false)
end)

runTest("profile id, or off for no profile", function()
    assertEqual(ProfileResolver.findProfileId({ id = "classic" }), "classic")
    assertEqual(ProfileResolver.findProfileId(nil), ProfileResolver.OFF_PROFILE_ID)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
