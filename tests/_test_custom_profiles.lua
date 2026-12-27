-- Usage: cd into the plugin dir, then `lua tests/_test_custom_profiles.lua`.
local OFF_PROFILE_ID = require("fleuron/core/profile_resolver").OFF_PROFILE_ID
local CLASSIC = { id = "classic", name = "Classic" }
local HEADPIECE = { ornament_id = "head", height_in_em = 3 }
local TAILPIECE = { ornament_id = "tail", height_in_em = 2 }
local OTHER_HEADPIECE = { ornament_id = "other", height_in_em = 4 }
local NOW = 1000
os.time = function() return NOW end
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["fleuron/core/custom_ornament_folder"] = {
    CORNERS = { findImagePath = function() return nil end },
}
package.loaded["fleuron/core/builtin_profiles"] = { PROFILES = { CLASSIC } }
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

runTest("new profile is added with its name and ornaments", function()
    local settings_store = buildSettingsStore({})
    local profile_id = CustomProfiles.saveNewProfile(settings_store, "Mine", { headpiece = HEADPIECE })
    local saved_profile = settings_store.custom_profiles[1]
    assertEqual(profile_id, "custom_1000")
    assertEqual(saved_profile.id, profile_id)
    assertEqual(saved_profile.name, "Mine")
    assertEqual(saved_profile.headpiece, HEADPIECE)
    assertEqual(saved_profile.tailpiece, nil)
    assertEqual(settings_store.save_count, 1)
end)

runTest("new profile takes the next free id after the current time and keeps broken entries", function()
    local broken_entry = { id = "custom_1001" }
    local settings_store = buildSettingsStore({ { id = "custom_1000", name = "First" }, broken_entry })
    local profile_id = CustomProfiles.saveNewProfile(settings_store, "Second", {})
    assertEqual(profile_id, "custom_1001")
    assertEqual(#settings_store.custom_profiles, 3)
    assertEqual(settings_store.custom_profiles[2], broken_entry)
end)

runTest("ornaments of a custom profile are replaced", function()
    local settings_store = buildSettingsStore({ { id = "custom_1", name = "Mine", headpiece = HEADPIECE } })
    local is_saved = CustomProfiles.saveOrnaments(settings_store, "custom_1",
        { headpiece = OTHER_HEADPIECE, tailpiece = TAILPIECE })
    local saved_profile = settings_store.custom_profiles[1]
    assertEqual(is_saved, true)
    assertEqual(saved_profile.name, "Mine")
    assertEqual(saved_profile.headpiece, OTHER_HEADPIECE)
    assertEqual(saved_profile.tailpiece, TAILPIECE)
    assertEqual(settings_store.save_count, 1)
end)

runTest("the page corners are saved with the ornaments", function()
    local corners = { top_left = { corner_id = "rc_01" } }
    local settings_store = buildSettingsStore({})
    CustomProfiles.saveNewProfile(settings_store, "Corners", { corners = corners })
    assertEqual(settings_store.custom_profiles[1].corners, corners)
end)

runTest("the page frame is saved with the ornaments and removed when there is none", function()
    local frame = { frame_id = "rf_19" }
    local settings_store = buildSettingsStore({})
    local profile_id = CustomProfiles.saveNewProfile(settings_store, "Framed", { frame = frame })
    assertEqual(settings_store.custom_profiles[1].frame, frame)
    CustomProfiles.saveOrnaments(settings_store, profile_id, { headpiece = HEADPIECE })
    assertEqual(settings_store.custom_profiles[1].frame, nil)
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
        assertEqual(CustomProfiles.saveOrnaments(settings_store, profile_id, { headpiece = HEADPIECE }), false, profile_id)
    end
    assertEqual(settings_store.save_count, 0)
    assertEqual(settings_store.custom_profiles[1].headpiece, nil)
end)

runTest("a custom profile is renamed and keeps its ornaments", function()
    local settings_store = buildSettingsStore({ { id = "custom_1", name = "Mine", headpiece = HEADPIECE } })
    assertEqual(CustomProfiles.renameProfile(settings_store, "custom_1", "Ours"), true)
    assertEqual(settings_store.custom_profiles[1].name, "Ours")
    assertEqual(settings_store.custom_profiles[1].headpiece, HEADPIECE)
    assertEqual(settings_store.save_count, 1)
end)

runTest("a custom profile is deleted and the others stay in order", function()
    local first_profile = { id = "custom_1", name = "First" }
    local third_profile = { id = "custom_3", name = "Third" }
    local settings_store = buildSettingsStore({ first_profile, { id = "custom_2", name = "Second" }, third_profile })
    assertEqual(CustomProfiles.deleteProfile(settings_store, "custom_2"), true)
    assertEqual(#settings_store.custom_profiles, 2)
    assertEqual(settings_store.custom_profiles[1], first_profile)
    assertEqual(settings_store.custom_profiles[2], third_profile)
    assertEqual(settings_store.save_count, 1)
end)

runTest("built-in, off and unknown ids are not renamed or deleted", function()
    local settings_store = buildSettingsStore({ { id = CLASSIC.id, name = "Fake classic" } })
    for _index, profile_id in ipairs({ CLASSIC.id, OFF_PROFILE_ID, "unknown" }) do
        assertEqual(CustomProfiles.renameProfile(settings_store, profile_id, "New"), false, profile_id)
        assertEqual(CustomProfiles.deleteProfile(settings_store, profile_id), false, profile_id)
    end
    assertEqual(settings_store.save_count, 0)
    assertEqual(#settings_store.custom_profiles, 1)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
