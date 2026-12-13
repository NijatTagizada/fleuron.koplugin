-- Usage: cd into the plugin dir, then `lua tests/_test_plugin_installer.lua`.
-- Works on real folders in a temporary folder; only the ZIP reader is fake.
local function runShell(command)
    local result = os.execute(command)
    return result == 0 or result == true
end

local function writeFile(file_path, content)
    runShell('mkdir -p "' .. file_path:match("^(.*)/[^/]+$") .. '"')
    local file = assert(io.open(file_path, "wb"))
    file:write(content)
    file:close()
end

local function readFile(file_path)
    local file = io.open(file_path, "rb")
    if not file then
        return nil
    end
    local content = file:read("*a")
    file:close()
    return content
end

-- Entries of the fake ZIP: { path, content }; failing_path makes that entry fail to unpack.
local fake_zip = { entries = {}, failing_path = nil, raises = false }

local FakeReader = {}
FakeReader.__index = FakeReader
function FakeReader:new()
    return setmetatable({}, FakeReader)
end
function FakeReader:open(zip_path)
    if fake_zip.raises then
        error("libarchive crashed")
    end
    if not readFile(zip_path) then
        self.err = "no such file"
        return nil
    end
    return true
end
function FakeReader:iterate()
    local index = 0
    return function()
        index = index + 1
        return fake_zip.entries[index]
    end
end
function FakeReader:extractToPath(entry_path, target_path)
    if entry_path == fake_zip.failing_path then
        self.err = "damaged entry"
        return false
    end
    for _index, entry in ipairs(fake_zip.entries) do
        if entry.path == entry_path then
            writeFile(target_path, entry.content)
        end
    end
    return true
end
function FakeReader:close() end

package.loaded["ffi/archiver"] = { Reader = FakeReader }
-- Like KOReader's purgeDir: removes what is inside first (following a link), then the folder itself.
package.loaded["ffi/util"] = {
    purgeDir = function(folder)
        runShell('rm -rf "' .. folder .. '"/* "' .. folder .. '"/.[!.]*')
        return runShell('rm -rf "' .. folder .. '"')
    end,
}
-- Like LuaFileSystem: attributes follows links, symlinkattributes reports them as "link".
local function readMode(path)
    if runShell('test -d "' .. path .. '"') then
        return "directory"
    end
    if runShell('test -f "' .. path .. '"') then
        return "file"
    end
    return nil
end
package.loaded["libs/libkoreader-lfs"] = {
    attributes = readMode,
    symlinkattributes = function(path)
        if runShell('test -L "' .. path .. '"') then
            return "link"
        end
        return readMode(path)
    end,
}
local PluginInstaller = dofile("fleuron/core/plugin_installer.lua")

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

local temporary_file = os.tmpname()
os.remove(temporary_file)
local PLUGINS_FOLDER = temporary_file .. "_plugins"
local PLUGIN_FOLDER = PLUGINS_FOLDER .. "/fleuron.koplugin"
local ZIP_PATH = PLUGINS_FOLDER .. "/fleuron.update.zip"
local NEW_PLUGIN_ENTRIES = {
    { path = "fleuron.koplugin/main.lua", content = "new main" },
    { path = "fleuron.koplugin/_meta.lua", content = "new meta" },
    { path = "fleuron.koplugin/fleuron/core/new_module.lua", content = "new module" },
}

-- A plugins folder with the installed plugin and a downloaded ZIP; the fake ZIP holds `entries`.
local function setUpPlugins(entries)
    runShell('rm -rf "' .. PLUGINS_FOLDER .. '"')
    writeFile(PLUGIN_FOLDER .. "/main.lua", "old main")
    writeFile(PLUGIN_FOLDER .. "/_meta.lua", "old meta")
    writeFile(PLUGIN_FOLDER .. "/fleuron/core/old_module.lua", "old module")
    writeFile(ZIP_PATH, "zip")
    fake_zip = { entries = entries }
end

local function isFolder(path)
    return runShell('test -d "' .. path .. '"')
end

-- Only the installed plugin is left in the plugins folder.
local function assertOnlyPluginLeft()
    assertEqual(readFile(ZIP_PATH), nil, "zip")
    assertEqual(isFolder(PLUGINS_FOLDER .. "/fleuron.update"), false, "unpack folder")
    assertEqual(isFolder(PLUGINS_FOLDER .. "/fleuron.backup"), false, "backup folder")
end

local function assertOldPluginKept()
    assertEqual(readFile(PLUGIN_FOLDER .. "/main.lua"), "old main")
    assertEqual(readFile(PLUGIN_FOLDER .. "/fleuron/core/old_module.lua"), "old module")
end

runTest("the ZIP is downloaded next to the plugin folder", function()
    assertEqual(PluginInstaller.findZipPath(PLUGIN_FOLDER), ZIP_PATH)
end)

runTest("an update replaces the whole plugin folder and leaves no work files", function()
    setUpPlugins(NEW_PLUGIN_ENTRIES)
    assertEqual(PluginInstaller.prepareUpdate(PLUGIN_FOLDER), true)
    assertOldPluginKept()
    assertEqual(PluginInstaller.installPreparedUpdate(PLUGIN_FOLDER), true)
    assertEqual(readFile(PLUGIN_FOLDER .. "/main.lua"), "new main")
    assertEqual(readFile(PLUGIN_FOLDER .. "/fleuron/core/new_module.lua"), "new module")
    assertEqual(readFile(PLUGIN_FOLDER .. "/fleuron/core/old_module.lua"), nil, "files of the old version are gone")
    assertOnlyPluginLeft()
end)

runTest("a ZIP without the plugin's main files is refused", function()
    setUpPlugins({ { path = "fleuron.koplugin/main.lua", content = "new main" } })
    local is_prepared, error_text = PluginInstaller.prepareUpdate(PLUGIN_FOLDER)
    assertEqual(is_prepared, nil)
    assertEqual(error_text, "the ZIP holds no Fleuron plugin")
    assertOldPluginKept()
    assertOnlyPluginLeft()
end)

runTest("a damaged ZIP is refused without changing the plugin", function()
    setUpPlugins(NEW_PLUGIN_ENTRIES)
    fake_zip.failing_path = "fleuron.koplugin/_meta.lua"
    local is_prepared, error_text = PluginInstaller.prepareUpdate(PLUGIN_FOLDER)
    assertEqual(is_prepared, nil)
    assertEqual(error_text, "damaged entry")
    assertOldPluginKept()
    assertOnlyPluginLeft()
end)

runTest("a crashing ZIP reader does not raise", function()
    setUpPlugins(NEW_PLUGIN_ENTRIES)
    fake_zip.raises = true
    local is_prepared, error_text = PluginInstaller.prepareUpdate(PLUGIN_FOLDER)
    assertEqual(is_prepared, nil)
    assertEqual(error_text:find("libarchive crashed", 1, true) ~= nil, true, error_text)
    assertOldPluginKept()
    assertOnlyPluginLeft()
end)

runTest("when the new folder cannot be put in place the old plugin is renamed back", function()
    setUpPlugins(NEW_PLUGIN_ENTRIES)
    local is_installed, error_text = PluginInstaller.installPreparedUpdate(PLUGIN_FOLDER)
    assertEqual(is_installed, nil)
    assertEqual(error_text ~= nil, true)
    assertOldPluginKept()
    assertEqual(isFolder(PLUGINS_FOLDER .. "/fleuron.backup"), false, "backup folder")
end)

runTest("a backup left from an earlier run does not block the update", function()
    setUpPlugins(NEW_PLUGIN_ENTRIES)
    writeFile(PLUGINS_FOLDER .. "/fleuron.backup/main.lua", "older main")
    assertEqual(PluginInstaller.prepareUpdate(PLUGIN_FOLDER), true)
    assertEqual(PluginInstaller.installPreparedUpdate(PLUGIN_FOLDER), true)
    assertEqual(readFile(PLUGIN_FOLDER .. "/main.lua"), "new main")
    assertOnlyPluginLeft()
end)

runTest("a plugin folder that links to a development copy is never changed or emptied", function()
    setUpPlugins(NEW_PLUGIN_ENTRIES)
    local development_folder = PLUGINS_FOLDER .. "/development"
    runShell('mv "' .. PLUGIN_FOLDER .. '" "' .. development_folder .. '"')
    runShell('ln -s "' .. development_folder .. '" "' .. PLUGIN_FOLDER .. '"')
    assertEqual(PluginInstaller.prepareUpdate(PLUGIN_FOLDER), true)
    local is_installed, error_text = PluginInstaller.installPreparedUpdate(PLUGIN_FOLDER)
    assertEqual(is_installed, nil)
    assertEqual(error_text, "the plugin folder is a link; update the folder it points to")
    assertEqual(runShell('test -L "' .. PLUGIN_FOLDER .. '"'), true, "link kept")
    assertEqual(readFile(development_folder .. "/main.lua"), "old main")
    assertEqual(readFile(development_folder .. "/fleuron/core/old_module.lua"), "old module")
    assertEqual(isFolder(PLUGINS_FOLDER .. "/fleuron.update"), false, "unpack folder")
end)

runShell('rm -rf "' .. PLUGINS_FOLDER .. '"')
print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
