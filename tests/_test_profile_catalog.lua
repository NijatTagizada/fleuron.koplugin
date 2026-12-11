-- Usage: cd into the plugin dir, then `lua tests/_test_profile_catalog.lua`.
local CLASSIC_ID = "classic"
package.loaded["fleuron/builtin_profiles"] = {
    DEFAULT_PROFILE_ID = CLASSIC_ID,
    PROFILES = { { id = CLASSIC_ID, name = "Classic" }, { id = "modern", name = "Modern" } },
}
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
local ProfileCatalog = dofile("fleuron/profile_catalog.lua")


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

runTest("built-in profiles come first, custom ones after", function()
    local ordered_profiles, profiles_by_id = ProfileCatalog.collectProfiles({ { id = "my_profile", name = "Mine" } })
    assertEqual(#ordered_profiles, 3)
    assertEqual(ordered_profiles[1].id, CLASSIC_ID)
    assertEqual(ordered_profiles[3].id, "my_profile")
    assertEqual(profiles_by_id.my_profile.name, "Mine")
end)

runTest("custom profile cannot replace a built-in one", function()
    local ordered_profiles, profiles_by_id = ProfileCatalog.collectProfiles({ { id = CLASSIC_ID, name = "Fake" } })
    assertEqual(#ordered_profiles, 2)
    assertEqual(profiles_by_id[CLASSIC_ID].name, "Classic")
end)

runTest("broken custom profiles are ignored", function()
    local ordered_profiles = ProfileCatalog.collectProfiles({
        { name = "No id" }, "broken", { id = 5, name = "Number id" }, { id = "no_name" }, { id = "table_name", name = {} },
    })
    assertEqual(#ordered_profiles, 2)
    assertEqual(#ProfileCatalog.collectProfiles(nil), 2)
    assertEqual(#ProfileCatalog.collectProfiles("broken"), 2)
end)

runTest("display name is the profile's name, or Off for no profile", function()
    assertEqual(ProfileCatalog.findDisplayName({ id = "modern", name = "Modern" }), "Modern")
    assertEqual(ProfileCatalog.findDisplayName(nil), "Off")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
