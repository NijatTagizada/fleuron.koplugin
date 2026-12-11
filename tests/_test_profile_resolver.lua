-- Usage: cd into the plugin dir, then `lua tests/_test_profile_resolver.lua`.
local ProfileResolver = dofile("fleuron/profile_resolver.lua")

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

local CLASSIC = { name = "Classic" }
local MODERN = { name = "Modern" }
local MY_PROFILE = { name = "My profile" }
local PROFILES_BY_ID = { classic = CLASSIC, modern = MODERN, my_profile = MY_PROFILE }

local function resolve(book_profile_id, all_books_profile_id)
    return ProfileResolver.resolveActiveProfile({
        book_profile_id = book_profile_id,
        all_books_profile_id = all_books_profile_id,
        profiles_by_id = PROFILES_BY_ID,
        default_profile_id = "classic",
    })
end

runTest("never chosen anything shows no ornaments", function()
    assertEqual(resolve(nil, nil), nil)
end)

runTest("book without its own choice follows all books", function()
    assertEqual(resolve(nil, "modern"), MODERN)
    assertEqual(resolve(nil, "off"), nil)
end)

runTest("book choice wins over all books", function()
    assertEqual(resolve("my_profile", "modern"), MY_PROFILE)
    assertEqual(resolve("modern", "off"), MODERN)
    assertEqual(resolve("off", "modern"), nil)
end)

runTest("deleted book profile falls back to the all books choice", function()
    assertEqual(resolve("deleted_profile", "modern"), MODERN)
    assertEqual(resolve("deleted_profile", "off"), nil)
    assertEqual(resolve("deleted_profile", nil), nil)
end)

runTest("deleted all books profile falls back to the default preset", function()
    assertEqual(resolve(nil, "deleted_profile"), CLASSIC)
    assertEqual(resolve("deleted_profile", "also_deleted"), CLASSIC)
end)

runTest("missing default preset gives no ornaments instead of an error", function()
    assertEqual(ProfileResolver.resolveActiveProfile({ all_books_profile_id = "deleted_profile" }), nil)
end)

runTest("all-books choice is off when never made or set to off", function()
    assertEqual(ProfileResolver.isAllBooksChoiceOff(nil), true)
    assertEqual(ProfileResolver.isAllBooksChoiceOff(ProfileResolver.OFF_PROFILE_ID), true)
    assertEqual(ProfileResolver.isAllBooksChoiceOff("classic"), false)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
