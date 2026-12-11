-- Usage: cd into the plugin dir, then `lua tests/_test_active_choice.lua`.
local OFF_PROFILE_ID = require("fleuron/profile_resolver").OFF_PROFILE_ID
local CLASSIC = { id = "classic", name = "Classic" }
local MODERN = { id = "modern", name = "Modern" }
local MY_PROFILE = { id = "my_profile", name = "Mine" }
local DELETED_PROFILE_ID = "deleted_profile"
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["fleuron/builtin_profiles"] = { DEFAULT_PROFILE_ID = CLASSIC.id, PROFILES = { CLASSIC, MODERN } }
local ActiveChoice = dofile("fleuron/active_choice.lua")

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

-- A settings store with fixed saved choices and the user's profile.
local function buildSettingsStore(all_books_profile_id, book_profile_id)
    return {
        readCustomProfiles = function() return { MY_PROFILE } end,
        readAllBooksProfileId = function() return all_books_profile_id end,
        readBookProfileId = function() return book_profile_id end,
    }
end

runTest("book without its own choice shows the all-books profile", function()
    local profile, is_following_all_books = ActiveChoice.resolve(buildSettingsStore(MODERN.id, nil))
    assertEqual(profile, MODERN)
    assertEqual(is_following_all_books, true)
end)

runTest("book's own choice wins, also a custom profile and off", function()
    local profile, is_following_all_books = ActiveChoice.resolve(buildSettingsStore(MODERN.id, MY_PROFILE.id))
    assertEqual(profile, MY_PROFILE)
    assertEqual(is_following_all_books, false)
    profile, is_following_all_books = ActiveChoice.resolve(buildSettingsStore(MODERN.id, OFF_PROFILE_ID))
    assertEqual(profile, nil)
    assertEqual(is_following_all_books, false)
end)

runTest("deleted profiles fall back to all books, then to the default preset", function()
    local profile, is_following_all_books = ActiveChoice.resolve(buildSettingsStore(DELETED_PROFILE_ID, DELETED_PROFILE_ID))
    assertEqual(profile, CLASSIC)
    assertEqual(is_following_all_books, true)
end)

runTest("nothing ever chosen shows no ornaments", function()
    local profile, is_following_all_books = ActiveChoice.resolve(buildSettingsStore(nil, nil))
    assertEqual(profile, nil)
    assertEqual(is_following_all_books, true)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
