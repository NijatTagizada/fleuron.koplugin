-- Usage: cd into the plugin dir, then `lua tests/_test_corner_catalog.lua`.
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["fleuron/core/plugin_paths"] = { PNG_EXTENSION = ".png", CORNER_FOLDER = "fleuron/corners/" }
local CUSTOM_CORNER_ID = "custom_6c6561662e706e67"
local custom_corner_ids = {}
package.loaded["fleuron/core/custom_ornament_folder"] = {
    CORNERS = {
        findImagePath = function(_folder, corner_id)
            return corner_id == CUSTOM_CORNER_ID and "/corners/leaf.png" or nil
        end,
        findDisplayName = function(_folder, corner_id) return corner_id == CUSTOM_CORNER_ID and "leaf" or nil end,
        listWithBuiltinIds = function(_folder, builtin_ids)
            local corner_ids = { unpack(custom_corner_ids) }
            for _index, corner_id in ipairs(builtin_ids) do
                table.insert(corner_ids, corner_id)
            end
            return corner_ids
        end,
    },
}

local CornerCatalog = dofile("fleuron/core/corner_catalog.lua")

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

runTest("the list has every corner image's id once, sorted", function()
    local image_ids = {}
    for file_name in io.popen('ls "fleuron/corners"'):lines() do
        table.insert(image_ids, file_name:match("^(.+)%.png$"))
    end
    table.sort(image_ids)
    assertEqual(#image_ids, 245, "image count")
    assertEqual(table.concat(CornerCatalog.listCornerIds(), " "), table.concat(image_ids, " "))
end)

runTest("the categories hold the expected number of corners", function()
    local expected_counts = { floral = 30, scrolls = 26, geometric = 11, woodcut = 27, animals = 151 }
    for category_id, expected_count in pairs(expected_counts) do
        assertEqual(#CornerCatalog.listCategoryCornerIds(category_id), expected_count, category_id)
    end
end)

runTest("a corner's image is found by its id", function()
    assertEqual(CornerCatalog.findImagePath("hm_007"), "fleuron/corners/hm_007.png")
end)

runTest("a corner is named after its id", function()
    assertEqual(CornerCatalog.findDisplayName("rc_01"), "RC-01")
end)

runTest("the user's own corners come first and are found by their id", function()
    custom_corner_ids = { CUSTOM_CORNER_ID }
    local corner_ids = CornerCatalog.listCornerIds()
    custom_corner_ids = {}
    assertEqual(#corner_ids, 246)
    assertEqual(corner_ids[1], CUSTOM_CORNER_ID)
    assertEqual(CornerCatalog.findImagePath(CUSTOM_CORNER_ID), "/corners/leaf.png")
    assertEqual(CornerCatalog.findDisplayName(CUSTOM_CORNER_ID), "leaf")
end)

runTest("an unknown or broken id has no image", function()
    assertEqual(CornerCatalog.findImagePath("rc_40"), nil)
    assertEqual(CornerCatalog.findImagePath("../frames/cf_01"), nil)
    assertEqual(CornerCatalog.findImagePath(nil), nil)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
