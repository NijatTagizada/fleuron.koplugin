-- Usage: cd into the plugin dir, then `lua tests/_test_ornament_categories.lua`.
local custom_ornament_ids = {}
package.loaded["fleuron/core/custom_ornament_folder"] = {
    listOrnamentIds = function() return custom_ornament_ids end,
}
local CATALOG_ORNAMENT_IDS = { "custom_6c656166", "fl_01", "vo_06" }
package.loaded["fleuron/core/ornament_catalog"] = {
    listOrnamentIds = function() return CATALOG_ORNAMENT_IDS end,
}
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }

local OrnamentCategories = dofile("fleuron/core/ornament_categories.lua")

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

local function listCategoryIds()
    local category_ids = {}
    for _index, category in ipairs(OrnamentCategories.listCategories()) do
        table.insert(category_ids, category.id)
    end
    return table.concat(category_ids, " ")
end

local BUILTIN_CATEGORY_IDS = "floral scrolls geometric emblems figures scenes objects sci_fi"

runTest("without the user's own ornaments: All, then the built-in categories", function()
    custom_ornament_ids = {}
    assertEqual(listCategoryIds(), "all " .. BUILTIN_CATEGORY_IDS)
end)

runTest("with the user's own ornaments, Mine comes after All", function()
    custom_ornament_ids = { "custom_6c656166" }
    assertEqual(listCategoryIds(), "all mine " .. BUILTIN_CATEGORY_IDS)
end)

runTest("All lists the catalog, Mine the user's own ornaments", function()
    custom_ornament_ids = { "custom_6c656166" }
    assertEqual(OrnamentCategories.listOrnamentIds(OrnamentCategories.ALL), CATALOG_ORNAMENT_IDS)
    assertEqual(OrnamentCategories.listOrnamentIds(OrnamentCategories.MINE), custom_ornament_ids)
end)

runTest("each category has its text", function()
    assertEqual(OrnamentCategories.findText(OrnamentCategories.ALL), "All")
    assertEqual(OrnamentCategories.findText("geometric"), "Geometric")
end)

runTest("every built-in ornament is in exactly one built-in category, and no category lists a missing one", function()
    local category_by_ornament_id = {}
    for _index, category in ipairs(OrnamentCategories.listCategories()) do
        if category.id ~= OrnamentCategories.ALL and category.id ~= OrnamentCategories.MINE then
            for _ornament_index, ornament_id in ipairs(OrnamentCategories.listOrnamentIds(category.id)) do
                assertEqual(category_by_ornament_id[ornament_id], nil, ornament_id .. " twice:")
                category_by_ornament_id[ornament_id] = category.id
            end
        end
    end
    local file_count = 0
    for file_name in io.popen('ls "fleuron/ornaments"'):lines() do
        local ornament_id = file_name:match("^(.+)%.png$")
        if ornament_id then
            file_count = file_count + 1
            assertEqual(category_by_ornament_id[ornament_id] ~= nil, true, ornament_id .. " in a category:")
            category_by_ornament_id[ornament_id] = nil
        end
    end
    assertEqual(next(category_by_ornament_id), nil, "listed without a file:")
    assertEqual(file_count, 211)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
