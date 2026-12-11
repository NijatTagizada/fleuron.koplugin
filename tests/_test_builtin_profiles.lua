-- Usage: cd into the plugin dir, then `lua tests/_test_builtin_profiles.lua`.
local ValueTypes = require("fleuron/value_types")
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["ffi/sha2"] = { bin_to_base64 = function(binary_string) return "PNG" .. #binary_string end }
local OrnamentCatalog = dofile("fleuron/ornament_catalog.lua")
local BuiltinProfiles = dofile("fleuron/builtin_profiles.lua")


local ORNAMENT_ROLES = { "headpiece", "tailpiece" }

local function describeOrnament(profile, role)
    return profile.id .. " " .. role
end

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
        assertEqual(ValueTypes.isString(profile.id), true)
        assertEqual(seen_ids[profile.id], nil, "duplicate id " .. profile.id)
        seen_ids[profile.id] = true
        assertEqual(ValueTypes.isString(profile.name), true)
        for _role_index, role in ipairs(ORNAMENT_ROLES) do
            local ornament_settings = profile[role]
            local context = describeOrnament(profile, role)
            if ornament_settings then
                assertEqual(ValueTypes.isString(OrnamentCatalog.findPngBase64(ornament_settings.ornament_id)), true, context)
                assertEqual(ValueTypes.isNumber(ornament_settings.height_in_em), true, context)
            end
        end
    end
end)

runTest("built-in profiles come in menu order", function()
    local profile_ids = {}
    for _index, profile in ipairs(BuiltinProfiles.PROFILES) do
        table.insert(profile_ids, profile.id)
    end
    assertEqual(table.concat(profile_ids, ","), "classic,antique,modern,poetry,fantasy")
end)

runTest("every size and space stays inside the allowed limits on 0.25 em steps", function()
    local function assertAllowed(value, minimum, maximum, context)
        assertEqual(value >= minimum and value <= maximum, true, context .. " out of range")
        assertEqual((value * 4) % 1, 0, context .. " not on a 0.25 step")
    end
    for _index, profile in ipairs(BuiltinProfiles.PROFILES) do
        for _role_index, role in ipairs(ORNAMENT_ROLES) do
            local ornament_settings = profile[role]
            local context = describeOrnament(profile, role)
            assertAllowed(ornament_settings.height_in_em, 1, 6, context .. " height")
            assertAllowed(ornament_settings.space_above_in_em, 0, 4, context .. " space above")
            assertAllowed(ornament_settings.space_below_in_em, 0, 4, context .. " space below")
        end
    end
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
