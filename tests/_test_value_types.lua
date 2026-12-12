-- Usage: cd into the plugin dir, then `lua tests/_test_value_types.lua`.
local ValueTypes = dofile("fleuron/core/value_types.lua")

local SAMPLE_TEXT = "text"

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

runTest("each check accepts only its own type", function()
    assertEqual(ValueTypes.isTable({}), true)
    assertEqual(ValueTypes.isTable(SAMPLE_TEXT), false)
    assertEqual(ValueTypes.isString(SAMPLE_TEXT), true)
    assertEqual(ValueTypes.isString(5), false)
    assertEqual(ValueTypes.isNumber(5), true)
    assertEqual(ValueTypes.isNumber("5"), false)
end)

runTest("empty or missing text is not a non-empty string", function()
    assertEqual(ValueTypes.isNonEmptyString(SAMPLE_TEXT), true)
    assertEqual(ValueTypes.isNonEmptyString(""), false)
    assertEqual(ValueTypes.isNonEmptyString(nil), false)
end)

runTest("readTable keeps tables and turns anything else into nil", function()
    local settings_table = {}
    assertEqual(ValueTypes.readTable(settings_table), settings_table)
    assertEqual(ValueTypes.readTable("broken"), nil)
    assertEqual(ValueTypes.readTable(nil), nil)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
