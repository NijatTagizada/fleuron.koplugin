-- Usage: cd into the plugin dir, then `lua tests/_test_limits.lua`.
local Limits = dofile("fleuron/core/limits.lua")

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

runTest("a value is rounded to the nearest step", function()
    assertEqual(Limits.clampToStep(73.4, 50, 150, 5), 75)
    assertEqual(Limits.clampToStep(72, 50, 150, 5), 70)
    assertEqual(Limits.clampToStep(0.8, 0, 4, 0.25), 0.75)
end)

runTest("a value outside the range becomes the nearest end", function()
    assertEqual(Limits.clampToStep(-3, 0, 10, 1), 0)
    assertEqual(Limits.clampToStep(1000, 50, 150, 5), 150)
end)

runTest("a value that is not a number becomes the default", function()
    assertEqual(Limits.clampOrDefault(nil, 0, 10, 1, 4), 4)
    assertEqual(Limits.clampOrDefault("8", 0, 10, 1, 4), 4)
    assertEqual(Limits.clampOrDefault(80, 0, 10, 1, 4), 10)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
