-- Usage: cd into the plugin dir, then `lua tests/_test_meta.lua`.
local ValueTypes = require("fleuron/core/value_types")
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }

local plugin_meta = dofile("_meta.lua")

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

runTest("meta: name equals the plugin directory id", function()
    assertEqual(plugin_meta.name, "fleuron")
end)

runTest("meta: fullname and description are set", function()
    assertEqual(plugin_meta.fullname, "Fleuron")
    assertEqual(ValueTypes.isString(plugin_meta.description), true)
end)

runTest("meta: version is semver", function()
    assertEqual(ValueTypes.isString(plugin_meta.version), true)
    assertEqual(plugin_meta.version:match("^%d+%.%d+%.%d+$") ~= nil, true, "version " .. tostring(plugin_meta.version))
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
