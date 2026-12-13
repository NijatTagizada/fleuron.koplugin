-- Usage: cd into the plugin dir, then `lua tests/_test_version_number.lua`.
local VersionNumber = dofile("fleuron/core/version_number.lua")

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

runTest("a higher part makes a version newer, compared as numbers", function()
    assertEqual(VersionNumber.isNewer("1.0.1", "1.0.0"), true)
    assertEqual(VersionNumber.isNewer("1.10.0", "1.9.0"), true)
    assertEqual(VersionNumber.isNewer("2.0.0", "1.99.99"), true)
    assertEqual(VersionNumber.isNewer("1.9.0", "1.10.0"), false)
end)

runTest("the same version is not newer, a missing part counts as 0", function()
    assertEqual(VersionNumber.isNewer("1.0.0", "1.0.0"), false)
    assertEqual(VersionNumber.isNewer("1.0", "1.0.0"), false)
    assertEqual(VersionNumber.isNewer("1.0.0.1", "1.0"), true)
end)

runTest("a leading v is ignored", function()
    assertEqual(VersionNumber.readTag("v1.2.0"), "1.2.0")
    assertEqual(VersionNumber.readTag("1.2.0"), "1.2.0")
    assertEqual(VersionNumber.isNewer("v1.1.0", "1.0.0"), true)
end)

runTest("a broken version does not raise", function()
    assertEqual(VersionNumber.isNewer("1.x.0", "1.0.0"), false)
    assertEqual(VersionNumber.isNewer(nil, "1.0.0"), false)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
