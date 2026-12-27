-- Usage: cd into the plugin dir, then `lua tests/_test_pagination.lua`.
local Pagination = dofile("fleuron/core/pagination.lua")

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

runTest("page count rounds up and is at least one", function()
    assertEqual(Pagination.countPages(6, 3), 2)
    assertEqual(Pagination.countPages(7, 3), 3)
    assertEqual(Pagination.countPages(0, 3), 1)
end)

runTest("a step stays within the first and the last page", function()
    assertEqual(Pagination.stepPage(2, 3, 1), 3)
    assertEqual(Pagination.stepPage(2, 3, -1), 1)
    assertEqual(Pagination.stepPage(3, 3, 1), 3)
    assertEqual(Pagination.stepPage(1, 3, -1), 1)
end)

runTest("an item's page", function()
    assertEqual(Pagination.findPageOfItem(1, 3), 1)
    assertEqual(Pagination.findPageOfItem(3, 3), 1)
    assertEqual(Pagination.findPageOfItem(4, 3), 2)
end)

runTest("a page holds its items; the last page may be shorter", function()
    local items = { "a", "b", "c", "d", "e", "f", "g" }
    local second_page = Pagination.sliceItems(items, 2, 3)
    assertEqual(#second_page, 3)
    assertEqual(second_page[1], "d")
    local last_page = Pagination.sliceItems(items, 3, 3)
    assertEqual(#last_page, 1)
    assertEqual(last_page[1], "g")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
