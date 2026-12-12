-- Usage: cd into the plugin dir, then `lua tests/_test_builtin_profiles.lua`.
local OrnamentLimits = require("fleuron/core/ornament_limits")
local OrnamentRole = require("fleuron/core/ornament_role")
local ValueTypes = require("fleuron/core/value_types")
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["libs/libkoreader-lfs"] = {
    attributes = function(path)
        local file = io.open(path, "rb")
        if not file then
            return nil
        end
        file:close()
        return "file"
    end,
    dir = function(folder) return io.popen('ls "' .. folder .. '"'):lines() end,
}
package.loaded["ffi/sha2"] = { bin_to_base64 = function(binary_string) return "PNG" .. #binary_string end }
local OrnamentCatalog = dofile("fleuron/core/ornament_catalog.lua")
local BuiltinProfiles = dofile("fleuron/core/builtin_profiles.lua")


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
        for _role_index, role in ipairs(OrnamentRole.ALL) do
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

runTest("every size and space stays inside the allowed limits on whole steps", function()
    local function assertAllowed(value, minimum, maximum, context)
        assertEqual(value >= minimum and value <= maximum, true, context .. " out of range")
        assertEqual((value / OrnamentLimits.STEP_IN_EM) % 1, 0, context .. " not on a whole step")
    end
    for _index, profile in ipairs(BuiltinProfiles.PROFILES) do
        for _role_index, role in ipairs(OrnamentRole.ALL) do
            local ornament_settings = profile[role]
            local context = describeOrnament(profile, role)
            assertAllowed(ornament_settings.height_in_em,
                OrnamentLimits.HEIGHT_MINIMUM_IN_EM, OrnamentLimits.HEIGHT_MAXIMUM_IN_EM, context .. " height")
            assertAllowed(ornament_settings.space_above_in_em,
                OrnamentLimits.SPACE_MINIMUM_IN_EM, OrnamentLimits.SPACE_MAXIMUM_IN_EM, context .. " space above")
            assertAllowed(ornament_settings.space_below_in_em,
                OrnamentLimits.SPACE_MINIMUM_IN_EM, OrnamentLimits.SPACE_MAXIMUM_IN_EM, context .. " space below")
        end
    end
end)

runTest("default ornament for a role has the preset sizes; unknown role gives nil", function()
    local new_ornament_id = "new_id"
    local classic_profile = BuiltinProfiles.PROFILES[1]
    local headpiece = BuiltinProfiles.buildDefaultOrnament(OrnamentRole.HEADPIECE, new_ornament_id)
    assertEqual(headpiece.ornament_id, new_ornament_id)
    assertEqual(headpiece.height_in_em, classic_profile[OrnamentRole.HEADPIECE].height_in_em)
    assertEqual(headpiece.position, classic_profile[OrnamentRole.HEADPIECE].position)
    assertEqual(BuiltinProfiles.buildDefaultOrnament(OrnamentRole.TAILPIECE, new_ornament_id).height_in_em,
        classic_profile[OrnamentRole.TAILPIECE].height_in_em)
    assertEqual(BuiltinProfiles.buildDefaultOrnament("divider", new_ornament_id), nil)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
