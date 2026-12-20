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

local warned_messages = {}
package.loaded["fleuron/core/plugin_logger"] = {
    warn = function(...) table.insert(warned_messages, table.concat({ ... }, " ")) end,
}

local function writeTemporaryFile(file_content)
    local file_path = os.tmpname()
    local file = assert(io.open(file_path, "wb"))
    file:write(file_content)
    file:close()
    return file_path
end

local JPG_BYTES = "\255\216\255\224jpg"
local CUSTOM_ORNAMENT_ID = "custom_6d616e2e6a7067"
local BROKEN_ORNAMENT_ID = "custom_62726f6b656e2e706e67"
local EMPTY_ORNAMENT_ID = "custom_656d7074792e706e67"
local image_path_by_custom_ornament_id = {
    [CUSTOM_ORNAMENT_ID] = writeTemporaryFile(JPG_BYTES),
    [BROKEN_ORNAMENT_ID] = writeTemporaryFile("this is not an image"),
    [EMPTY_ORNAMENT_ID] = writeTemporaryFile(""),
}
local UPPERCASE_PNG_ORNAMENT_ID = "custom_4c4541462e504e47"
image_path_by_custom_ornament_id[UPPERCASE_PNG_ORNAMENT_ID] = "/ornaments/LEAF.PNG"
local custom_ornament_ids = { CUSTOM_ORNAMENT_ID }
package.loaded["fleuron/core/custom_ornament_folder"] = {
    findImagePath = function(ornament_id) return image_path_by_custom_ornament_id[ornament_id] end,
    findDisplayName = function(ornament_id) return ornament_id == CUSTOM_ORNAMENT_ID and "man" or nil end,
    listOrnamentIds = function()
        local ornament_ids = {}
        for index, ornament_id in ipairs(custom_ornament_ids) do
            ornament_ids[index] = ornament_id
        end
        return ornament_ids
    end,
}

local OrnamentCatalog = dofile("fleuron/core/ornament_catalog.lua")

local KNOWN_ORNAMENT_ID = "vd_36"
local NOT_YET_READ_ORNAMENT_ID = "vo_01"
local ORNAMENT_FILE_COUNT = 211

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
    local png_base64 = assert(OrnamentCatalog.findImageBase64(KNOWN_ORNAMENT_ID), "known ornament has no data")
    assertEqual(png_base64:sub(1, 8), "iVBORw0K", "png signature")
    assertEqual(png_base64:find("[^%w%+/=]"), nil, "only base64 characters")
end)

runTest("an ornament file is read and encoded only once", function()
    encoded_file_count = 0
    local first_png_base64 = OrnamentCatalog.findImageBase64(NOT_YET_READ_ORNAMENT_ID)
    local second_png_base64 = OrnamentCatalog.findImageBase64(NOT_YET_READ_ORNAMENT_ID)
    assertEqual(first_png_base64, second_png_base64)
    assertEqual(encoded_file_count, 1)
end)

runTest("the user's ornaments come first, then every built-in ornament file once, sorted", function()
    local ornament_ids = OrnamentCatalog.listOrnamentIds()
    assertEqual(#ornament_ids, 1 + ORNAMENT_FILE_COUNT)
    assertEqual(ornament_ids[1], CUSTOM_ORNAMENT_ID)
    for index = 3, #ornament_ids do
        assertEqual(ornament_ids[index - 1] < ornament_ids[index], true, ornament_ids[index])
    end
end)

runTest("a built-in ornament's image is told from the user's own", function()
    assertEqual(OrnamentCatalog.isBuiltinImagePath(OrnamentCatalog.findImagePath(KNOWN_ORNAMENT_ID)), true)
    assertEqual(OrnamentCatalog.isBuiltinImagePath(OrnamentCatalog.findImagePath(CUSTOM_ORNAMENT_ID)), false)
end)

runTest("the user's folder is listed again on every call", function()
    table.insert(custom_ornament_ids, "custom_6e65772e706e67")
    local ornament_ids = OrnamentCatalog.listOrnamentIds()
    table.remove(custom_ornament_ids)
    assertEqual(#ornament_ids, 2 + ORNAMENT_FILE_COUNT)
    assertEqual(ornament_ids[2], "custom_6e65772e706e67")
    assertEqual(#OrnamentCatalog.listOrnamentIds(), 1 + ORNAMENT_FILE_COUNT)
end)

runTest("a custom ornament is found in the user's folder", function()
    assertEqual(OrnamentCatalog.findImagePath(CUSTOM_ORNAMENT_ID), image_path_by_custom_ornament_id[CUSTOM_ORNAMENT_ID])
    assertEqual(OrnamentCatalog.findImageBase64(CUSTOM_ORNAMENT_ID), encodeBase64(JPG_BYTES))
end)

runTest("a built-in ornament is named like VO-06, the user's own by its file name", function()
    assertEqual(OrnamentCatalog.findDisplayName("vo_06"), "VO-06")
    assertEqual(OrnamentCatalog.findDisplayName(CUSTOM_ORNAMENT_ID), "man")
end)

runTest("only PNG images have a png path", function()
    assertEqual(OrnamentCatalog.findPngPath(KNOWN_ORNAMENT_ID), OrnamentCatalog.findImagePath(KNOWN_ORNAMENT_ID))
    assertEqual(OrnamentCatalog.findPngPath(UPPERCASE_PNG_ORNAMENT_ID), "/ornaments/LEAF.PNG")
    assertEqual(OrnamentCatalog.findPngPath(CUSTOM_ORNAMENT_ID), nil)
    assertEqual(OrnamentCatalog.findPngPath("missing_ornament"), nil)
end)

runTest("a file that is not a PNG or JPG gives no image and is logged", function()
    warned_messages = {}
    assertEqual(OrnamentCatalog.findImageBase64(BROKEN_ORNAMENT_ID), nil)
    assertEqual(OrnamentCatalog.findImageBase64(EMPTY_ORNAMENT_ID), nil)
    assertEqual(#warned_messages, 2)
    local broken_image_path = image_path_by_custom_ornament_id[BROKEN_ORNAMENT_ID]
    assertEqual(warned_messages[1]:find(broken_image_path, 1, true) ~= nil, true, warned_messages[1])
end)

runTest("known ornament has a png path, unknown or unsafe ids have none", function()
    assertEqual(OrnamentCatalog.findImagePath(KNOWN_ORNAMENT_ID):match("[^/]+$"), KNOWN_ORNAMENT_ID .. ".png")
    assertEqual(OrnamentCatalog.findImagePath("missing_ornament"), nil)
    assertEqual(OrnamentCatalog.findImagePath("../main"), nil)
end)

runTest("unknown or unsafe ids give nil", function()
    assertEqual(OrnamentCatalog.findImageBase64("missing_ornament"), nil)
    assertEqual(OrnamentCatalog.findImageBase64(nil), nil)
    assertEqual(OrnamentCatalog.findImageBase64("../main"), nil)
    assertEqual(OrnamentCatalog.findImageBase64(KNOWN_ORNAMENT_ID .. ".png"), nil)
end)

for _ornament_id, image_path in pairs(image_path_by_custom_ornament_id) do
    os.remove(image_path)
end

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
