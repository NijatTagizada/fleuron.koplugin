-- Usage: cd into the plugin dir, then `lua tests/_test_file_reader.lua`.
local FileReader = dofile("fleuron/core/file_reader.lua")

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

local file_path = os.tmpname()
local file = assert(io.open(file_path, "wb"))
file:write("first\r\nsecond")
file:close()

runTest("the whole file is read unchanged", function()
    assertEqual(FileReader.readFile(file_path), "first\r\nsecond")
end)

runTest("with a byte count only the start is read, or all of a shorter file", function()
    assertEqual(FileReader.readFile(file_path, 5), "first")
    assertEqual(FileReader.readFile(file_path, 100), "first\r\nsecond")
end)

runTest("a missing file gives nil", function()
    assertEqual(FileReader.readFile(file_path .. ".missing"), nil)
end)

os.remove(file_path)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
