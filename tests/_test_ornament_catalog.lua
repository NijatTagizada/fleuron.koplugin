-- Usage: cd into the plugin dir, then `lua tests/_test_ornament_catalog.lua`.
local BASE64_ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local encoded_file_count = 0

-- Same output as KOReader's sha2.bin_to_base64, written with arithmetic for plain Lua 5.1.
local function encodeBase64(binary_string)
    encoded_file_count = encoded_file_count + 1
    local encoded_parts = {}
    for block_start = 1, #binary_string, 3 do
        local first_byte, second_byte, third_byte = binary_string:byte(block_start, block_start + 2)
        local block_value = first_byte * 65536 + (second_byte or 0) * 256 + (third_byte or 0)
        local symbols = {}
        for symbol_index = 1, 4 do
            local six_bits = math.floor(block_value / 2 ^ (6 * (4 - symbol_index))) % 64
            symbols[symbol_index] = BASE64_ALPHABET:sub(six_bits + 1, six_bits + 1)
        end
        if not second_byte then
            symbols[3] = "="
        end
        if not third_byte then
            symbols[4] = "="
        end
        table.insert(encoded_parts, table.concat(symbols))
    end
    return table.concat(encoded_parts)
end
package.loaded["ffi/sha2"] = { bin_to_base64 = encodeBase64 }
package.loaded["libs/libkoreader-lfs"] = {
    attributes = function(path)
        local file = io.open(path, "rb")
        if not file then
            return nil
        end
        file:close()
        return "file"
    end,
    dir = function(folder) return io.popen('ls "' .. folder .. '"'):lines() end,
}

local OrnamentCatalog = dofile("fleuron/core/ornament_catalog.lua")

local KNOWN_ORNAMENT_ID = "vd_36"
local NOT_YET_READ_ORNAMENT_ID = "vo_01"
local ORNAMENT_FILE_COUNT = 173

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

runTest("base64 helper matches the standard encoding", function()
    assertEqual(encodeBase64("Man"), "TWFu")
    assertEqual(encodeBase64("Ma"), "TWE=")
    assertEqual(encodeBase64("M"), "TQ==")
end)

runTest("known ornament gives base64 png data", function()
    local png_base64 = assert(OrnamentCatalog.findPngBase64(KNOWN_ORNAMENT_ID), "known ornament has no data")
    assertEqual(png_base64:sub(1, 8), "iVBORw0K", "png signature")
    assertEqual(png_base64:find("[^%w%+/=]"), nil, "only base64 characters")
end)

runTest("an ornament file is read and encoded only once", function()
    encoded_file_count = 0
    local first_png_base64 = OrnamentCatalog.findPngBase64(NOT_YET_READ_ORNAMENT_ID)
    local second_png_base64 = OrnamentCatalog.findPngBase64(NOT_YET_READ_ORNAMENT_ID)
    assertEqual(first_png_base64, second_png_base64)
    assertEqual(encoded_file_count, 1)
end)

runTest("every ornament file is listed once, sorted", function()
    local ornament_ids = OrnamentCatalog.listOrnamentIds()
    assertEqual(#ornament_ids, ORNAMENT_FILE_COUNT)
    for index = 2, #ornament_ids do
        assertEqual(ornament_ids[index - 1] < ornament_ids[index], true, ornament_ids[index])
    end
end)

runTest("known ornament has a png path, unknown or unsafe ids have none", function()
    assertEqual(OrnamentCatalog.findPngPath(KNOWN_ORNAMENT_ID):match("[^/]+$"), KNOWN_ORNAMENT_ID .. ".png")
    assertEqual(OrnamentCatalog.findPngPath("missing_ornament"), nil)
    assertEqual(OrnamentCatalog.findPngPath("../main"), nil)
end)

runTest("unknown or unsafe ids give nil", function()
    assertEqual(OrnamentCatalog.findPngBase64("missing_ornament"), nil)
    assertEqual(OrnamentCatalog.findPngBase64(nil), nil)
    assertEqual(OrnamentCatalog.findPngBase64("../main"), nil)
    assertEqual(OrnamentCatalog.findPngBase64(KNOWN_ORNAMENT_ID .. ".png"), nil)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
