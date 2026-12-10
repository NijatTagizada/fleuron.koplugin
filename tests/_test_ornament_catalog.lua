-- Usage: cd into the plugin dir, then `lua tests/_test_ornament_catalog.lua`.
local OrnamentCatalog = dofile("fleuron/ornament_catalog.lua")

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

runTest("known ornament gives base64 png data", function()
    local png_base64 = OrnamentCatalog.findPngBase64("test_headpiece")
    assertEqual(type(png_base64), "string")
    assertEqual(png_base64:sub(1, 8), "iVBORw0K", "png signature")
    assertEqual(png_base64:find("[^%w%+/=]"), nil, "only base64 characters")
end)

runTest("unknown ornament gives nil", function()
    assertEqual(OrnamentCatalog.findPngBase64("missing_ornament"), nil)
    assertEqual(OrnamentCatalog.findPngBase64(nil), nil)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
