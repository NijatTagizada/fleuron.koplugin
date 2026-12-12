-- Usage: cd into the plugin dir, then `lua tests/_test_ornament_limits.lua`.
local OrnamentLimits = dofile("fleuron/core/ornament_limits.lua")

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

runTest("height is rounded to the step and kept inside the limits", function()
    assertEqual(OrnamentLimits.clampHeight(3), 3)
    assertEqual(OrnamentLimits.clampHeight(2.6), 2.5)
    assertEqual(OrnamentLimits.clampHeight(0.2), OrnamentLimits.HEIGHT_MINIMUM_IN_EM)
    assertEqual(OrnamentLimits.clampHeight(40), OrnamentLimits.HEIGHT_MAXIMUM_IN_EM)
end)

runTest("missing height leaves the ornament out", function()
    assertEqual(OrnamentLimits.clampHeight(nil), nil)
    assertEqual(OrnamentLimits.clampHeight("3"), nil)
end)

runTest("space is rounded to the step and kept inside the limits; missing space is none", function()
    assertEqual(OrnamentLimits.clampSpace(0.8), 0.75)
    assertEqual(OrnamentLimits.clampSpace(-1), OrnamentLimits.SPACE_MINIMUM_IN_EM)
    assertEqual(OrnamentLimits.clampSpace(10), OrnamentLimits.SPACE_MAXIMUM_IN_EM)
    assertEqual(OrnamentLimits.clampSpace(nil), OrnamentLimits.SPACE_MINIMUM_IN_EM)
end)

runTest("ornament copy has clamped sizes; broken or heightless settings give nil", function()
    local ornament_id, position = "head", "below"
    local ornament_settings = { ornament_id = ornament_id, height_in_em = 9, space_below_in_em = 0.8, position = position }
    local ornament = OrnamentLimits.clampOrnament(ornament_settings)
    assertEqual(ornament.ornament_id, ornament_id)
    assertEqual(ornament.height_in_em, OrnamentLimits.HEIGHT_MAXIMUM_IN_EM)
    assertEqual(ornament.space_above_in_em, OrnamentLimits.SPACE_MINIMUM_IN_EM)
    assertEqual(ornament.space_below_in_em, 0.75)
    assertEqual(ornament.position, position)
    assertEqual(ornament_settings.height_in_em, 9, "settings untouched")
    assertEqual(OrnamentLimits.clampOrnament({ ornament_id = ornament_id }), nil)
    assertEqual(OrnamentLimits.clampOrnament("broken"), nil)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
