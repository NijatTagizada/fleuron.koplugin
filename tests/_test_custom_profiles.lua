-- Usage: cd into the plugin dir, then `lua tests/_test_custom_profiles.lua`.
local OFF_PROFILE_ID = require("fleuron/core/profile_resolver").OFF_PROFILE_ID
local CLASSIC = { id = "classic", name = "Classic" }
local HEADPIECE = { ornament_id = "head", height_in_em = 3 }
local TAILPIECE = { ornament_id = "tail", height_in_em = 2 }
local OTHER_HEADPIECE = { ornament_id = "other", height_in_em = 4 }
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["fleuron/core/builtin_profiles"] = { DEFAULT_PROFILE_ID = CLASSIC.id, PROFILES = { CLASSIC } }
local CustomProfiles = dofile("fleuron/core/custom_profiles.lua")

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

-- A settings store holding the custom profiles; save_count counts the saves.
local function buildSettingsStore(custom_profiles)
    local settings_store = { custom_profiles = custom_profiles, save_count = 0 }
    function settings_store:readCustomProfiles() return self.custom_profiles end
    function settings_store:saveCustomProfiles(saved_profiles)
        self.custom_profiles = saved_profiles
        self.save_count = self.save_count + 1
    end
    return settings_store
end

runTest("only a valid custom profile counts as custom", function()
    local settings_store = buildSettingsStore({
        { id = "custom_1", name = "Mine" },
        { id = "broken" },
        { id = CLASSIC.id, name = "Fake classic" },
    })
    assertEqual(CustomProfiles.isCustomProfileId(settings_store, "custom_1"), true)
    assertEqual(CustomProfiles.isCustomProfileId(settings_store, "broken"), false)
    assertEqual(CustomProfiles.isCustomProfileId(settings_store, CLASSIC.id), false)
    assertEqual(CustomProfiles.isCustomProfileId(settings_store, OFF_PROFILE_ID), false)
end)

runTest("new profile is added with its name and ornaments", function()
    local settings_store = buildSettingsStore({})
    local profile_id = CustomProfiles.saveNewProfile(settings_store, "Mine", { headpiece = HEADPIECE })
    local saved_profile = settings_store.custom_profiles[1]
    assertEqual(profile_id, "custom_1")
    assertEqual(saved_profile.id, profile_id)
    assertEqual(saved_profile.name, "Mine")
    assertEqual(saved_profile.headpiece, HEADPIECE)
    assertEqual(saved_profile.tailpiece, nil)
    assertEqual(settings_store.save_count, 1)
end)

runTest("new profile takes the first free id and keeps broken entries", function()
    local broken_entry = { id = "custom_2" }
    local settings_store = buildSettingsStore({ { id = "custom_1", name = "First" }, broken_entry })
    local profile_id = CustomProfiles.saveNewProfile(settings_store, "Second", {})
    assertEqual(profile_id, "custom_2")
    assertEqual(#settings_store.custom_profiles, 3)
    assertEqual(settings_store.custom_profiles[2], broken_entry)
end)

runTest("ornaments of a custom profile are replaced", function()
    local settings_store = buildSettingsStore({ { id = "custom_1", name = "Mine", headpiece = HEADPIECE } })
    CustomProfiles.saveOrnaments(settings_store, "custom_1", { headpiece = OTHER_HEADPIECE, tailpiece = TAILPIECE })
    local saved_profile = settings_store.custom_profiles[1]
    assertEqual(saved_profile.name, "Mine")
    assertEqual(saved_profile.headpiece, OTHER_HEADPIECE)
    assertEqual(saved_profile.tailpiece, TAILPIECE)
    assertEqual(settings_store.save_count, 1)
end)

runTest("the profile the catalog uses is the one replaced", function()
    local settings_store = buildSettingsStore({
        { id = "custom_1" },
        { id = "custom_1", name = "Mine", headpiece = HEADPIECE },
    })
    CustomProfiles.saveOrnaments(settings_store, "custom_1", { headpiece = OTHER_HEADPIECE })
    assertEqual(settings_store.custom_profiles[1].headpiece, nil)
    assertEqual(settings_store.custom_profiles[2].headpiece, OTHER_HEADPIECE)
end)

runTest("built-in, off and unknown ids are not saved", function()
    local settings_store = buildSettingsStore({ { id = CLASSIC.id, name = "Fake classic" } })
    for _index, profile_id in ipairs({ CLASSIC.id, OFF_PROFILE_ID, "unknown" }) do
        CustomProfiles.saveOrnaments(settings_store, profile_id, { headpiece = HEADPIECE })
    end
    assertEqual(settings_store.save_count, 0)
    assertEqual(settings_store.custom_profiles[1].headpiece, nil)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
