-- Usage: cd into the plugin dir, then `lua tests/_test_builtin_profiles.lua`.
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["ffi/sha2"] = { bin_to_base64 = function(binary_string) return "PNG" .. #binary_string end }
local OrnamentCatalog = dofile("fleuron/ornament_catalog.lua")
local BuiltinProfiles = dofile("fleuron/builtin_profiles.lua")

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

runTest("default profile is one of the built-in profiles", function()
    local is_default_found = false
    for _index, profile in ipairs(BuiltinProfiles.PROFILES) do
        if profile.id == BuiltinProfiles.DEFAULT_PROFILE_ID then
            is_default_found = true
        end
    end
    assertEqual(is_default_found, true)
end)

runTest("every built-in profile has an id, a name and known ornaments", function()
    local seen_ids = {}
    for _index, profile in ipairs(BuiltinProfiles.PROFILES) do
        assertEqual(type(profile.id), "string")
        assertEqual(seen_ids[profile.id], nil, "duplicate id " .. profile.id)
        seen_ids[profile.id] = true
        assertEqual(type(profile.name), "string")
        for _role_index, role in ipairs({ "headpiece", "tailpiece" }) do
            local ornament_settings = profile[role]
            if ornament_settings then
                assertEqual(type(OrnamentCatalog.findPngBase64(ornament_settings.ornament_id)), "string",
                    profile.id .. " " .. role)
                assertEqual(type(ornament_settings.height_in_em), "number", profile.id .. " " .. role)
            end
        end
    end
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
