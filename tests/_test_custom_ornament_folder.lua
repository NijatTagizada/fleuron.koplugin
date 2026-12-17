-- Usage: cd into the plugin dir, then `lua tests/_test_custom_ornament_folder.lua`.
local function makeTemporaryFolder()
    local folder_path = os.tmpname()
    os.remove(folder_path)
    os.execute('mkdir -p "' .. folder_path .. '"')
    return folder_path
end

local function writeFile(file_path)
    local file = assert(io.open(file_path, "w"))
    file:write("image")
    file:close()
end

local function encodeHex(text)
    return (text:gsub(".", function(character) return string.format("%02x", character:byte()) end))
end

local SETTINGS_FOLDER = makeTemporaryFolder()
local ORNAMENT_FOLDER = SETTINGS_FOLDER .. "/fleuron/ornaments/"
local warned_messages = {}
local is_make_path_failing = false

package.loaded["datastorage"] = { getSettingsDir = function() return SETTINGS_FOLDER end }
package.loaded["fleuron/core/plugin_logger"] = {
    warn = function(...) table.insert(warned_messages, table.concat({ ... }, " ")) end,
}
package.loaded["libs/libkoreader-lfs"] = {
    attributes = function(path, attribute_name)
        assert(attribute_name == "mode")
        if os.execute('test -d "' .. path .. '"') == 0 then
            return "directory"
        end
        if os.execute('test -f "' .. path .. '"') == 0 then
            return "file"
        end
        return nil
    end,
    dir = function(folder) return io.popen('ls -a "' .. folder .. '"'):lines() end,
}
package.loaded["util"] = {
    makePath = function(path)
        if is_make_path_failing then
            return nil, "read-only"
        end
        os.execute('mkdir -p "' .. path .. '"')
        return true
    end,
}

local CustomOrnamentFolder = dofile("fleuron/core/custom_ornament_folder.lua")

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

runTest("a missing folder lists no ornaments", function()
    assertEqual(#CustomOrnamentFolder.listOrnamentIds(), 0)
end)

runTest("a folder that cannot be made is logged", function()
    is_make_path_failing = true
    CustomOrnamentFolder.createFolder()
    is_make_path_failing = false
    assertEqual(#warned_messages, 1)
    assertEqual(warned_messages[1]:find("read-only", 1, true) ~= nil, true, warned_messages[1])
end)

runTest("the folder is made in the settings folder", function()
    CustomOrnamentFolder.createFolder()
    assertEqual(os.execute('test -d "' .. ORNAMENT_FOLDER .. '"'), 0)
end)

runTest("only image files are listed, sorted by file name, each with its own id", function()
    for _index, file_name in ipairs({ "leaf.png", "leaf.jpg", "PHOTO.JPEG", "my leaf.png", "my_leaf.png",
            "çiçek.png", "._leaf.png", "notes.txt" }) do
        writeFile(ORNAMENT_FOLDER .. file_name)
    end
    os.execute('mkdir -p "' .. ORNAMENT_FOLDER .. 'folder.png"')

    local expected_file_names = { "PHOTO.JPEG", "leaf.jpg", "leaf.png", "my leaf.png", "my_leaf.png", "çiçek.png" }
    local ornament_ids = CustomOrnamentFolder.listOrnamentIds()
    assertEqual(#ornament_ids, #expected_file_names)
    for index, file_name in ipairs(expected_file_names) do
        assertEqual(CustomOrnamentFolder.findImagePath(ornament_ids[index]), ORNAMENT_FOLDER .. file_name, file_name)
    end
end)

runTest("the id is the prefix and the file name in hex", function()
    assertEqual(CustomOrnamentFolder.findImagePath("custom_6c6561662e706e67"), ORNAMENT_FOLDER .. "leaf.png")
end)

runTest("the display name is the file name without its extension", function()
    assertEqual(CustomOrnamentFolder.findDisplayName("custom_" .. encodeHex("my.leaf.png")), "my.leaf")
    assertEqual(CustomOrnamentFolder.findDisplayName("custom_" .. encodeHex("çiçek.JPEG")), "çiçek")
    assertEqual(CustomOrnamentFolder.findDisplayName("vd_36"), nil)
    assertEqual(CustomOrnamentFolder.findDisplayName(nil), nil)
end)

runTest("ids that are not custom, broken or unsafe have no path", function()
    writeFile(SETTINGS_FOLDER .. "/fleuron/outside.png")
    for _index, ornament_id in ipairs({
        nil, 42, "vd_36", "custom_", "custom_6", "custom_zz",
        "custom_" .. encodeHex("gone.png"),
        "custom_" .. encodeHex("notes.txt"),
        "custom_" .. encodeHex("._leaf.png"),
        "custom_" .. encodeHex("folder.png"),
        "custom_" .. encodeHex("../outside.png"),
    }) do
        assertEqual(CustomOrnamentFolder.findImagePath(ornament_id), nil, tostring(ornament_id))
    end
end)

os.execute('rm -rf "' .. SETTINGS_FOLDER .. '"')

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
