-- Usage: cd into the plugin dir, then `lua tests/_test_corner_categories.lua`.
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
local CornerCatalog = require("fleuron/core/corner_catalog")
local CornerCategories = dofile("fleuron/core/corner_categories.lua")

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

runTest("the categories are offered in order, All first", function()
    local category_ids = {}
    for _index, category in ipairs(CornerCategories.listCategories()) do
        table.insert(category_ids, category.id)
    end
    assertEqual(table.concat(category_ids, " "), "all floral scrolls geometric woodcut animals")
end)

runTest("every corner is in a category the Gallery offers, All lists them all", function()
    local corner_count = 0
    for _index, category in ipairs(CornerCategories.listCategories()) do
        if category.id ~= "all" then
            corner_count = corner_count + #CornerCategories.listCornerIds(category.id)
        end
    end
    assertEqual(corner_count, #CornerCatalog.listCornerIds())
    assertEqual(#CornerCategories.listCornerIds("all"), corner_count)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
