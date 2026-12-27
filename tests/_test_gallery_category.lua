-- Usage: cd into the plugin dir, then `lua tests/_test_gallery_category.lua`.
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
local GalleryCategory = dofile("fleuron/core/gallery_category.lua")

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

runTest("a category's text is found by its id", function()
    assertEqual(GalleryCategory.findText(GalleryCategory.ALL.id), "All")
    assertEqual(GalleryCategory.findText("sci_fi"), "Sci-fi")
    assertEqual(GalleryCategory.findText("unknown"), nil)
end)

runTest("Mine comes after All, and only when the user has own images", function()
    local builtin_categories = { GalleryCategory.WOODCUT, GalleryCategory.FLORAL }
    local function listCategoryIds(custom_ids)
        local category_ids = {}
        local custom_folder = { listOrnamentIds = function() return custom_ids end }
        for _index, category in ipairs(GalleryCategory.listWithMine(custom_folder, builtin_categories)) do
            table.insert(category_ids, category.id)
        end
        return table.concat(category_ids, " ")
    end
    assertEqual(listCategoryIds({}), "all woodcut floral")
    assertEqual(listCategoryIds({ "custom_6c656166" }), "all mine woodcut floral")
    assertEqual(#builtin_categories, 2)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
