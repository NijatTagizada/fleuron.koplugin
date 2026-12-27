-- Usage: cd into the plugin dir, then `lua tests/_test_frame_categories.lua`.
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
local FrameCatalog = require("fleuron/core/frame_catalog")
local FrameCategories = dofile("fleuron/core/frame_categories.lua")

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
    for _index, category in ipairs(FrameCategories.listCategories()) do
        table.insert(category_ids, category.id)
    end
    assertEqual(table.concat(category_ids, " "), "all floral scrolls geometric patterns rustic")
end)

runTest("All lists every frame, a category its own ones in the same order", function()
    assertEqual(#FrameCategories.listFrameIds("all"), #FrameCatalog.listFrameIds())
    assertEqual(table.concat(FrameCategories.listFrameIds("rustic"), " "), "cf_08 cf_13 cf_14 rf_44 vf_21")
end)

runTest("every frame is in a category the Gallery offers", function()
    local frame_count = 0
    for _index, category in ipairs(FrameCategories.listCategories()) do
        if category.id ~= "all" then
            frame_count = frame_count + #FrameCategories.listFrameIds(category.id)
        end
    end
    assertEqual(frame_count, #FrameCatalog.listFrameIds())
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
