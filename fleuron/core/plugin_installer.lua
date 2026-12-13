-- Installs a release ZIP over the plugin folder, keeping the old folder until the new one is in place.
-- prepareUpdate (slow) unpacks the ZIP next to the plugin folder and checks it;
-- installPreparedUpdate (fast) swaps the folders with renames, so a failure never leaves a half-written
-- plugin: the old folder is renamed back. KOReader loads only folders ending in ".koplugin", so the work
-- folders next to the plugin are never loaded.
-- Never raises: failures come back as nil and a short error text.
local Archiver = require("ffi/archiver")
local FileUtil = require("ffi/util")
local lfs = require("libs/libkoreader-lfs")

local PluginInstaller = {}

-- The release ZIP holds the plugin in this folder.
local ARCHIVE_ROOT_FOLDER = "fleuron.koplugin"
local REQUIRED_FILES = { "main.lua", "_meta.lua" }
local ZIP_FILE_NAME = "fleuron.update.zip"
local UNPACK_FOLDER_NAME = "fleuron.update"
local BACKUP_FOLDER_NAME = "fleuron.backup"

-- A path in the folder that holds the plugin folder.
local function buildSiblingPath(plugin_folder, name)
    return plugin_folder:match("^(.*)/[^/]+$") .. "/" .. name
end

-- symlinkattributes does not follow links, so a link is never emptied through.
local function removeFolder(folder)
    if lfs.symlinkattributes(folder, "mode") == "directory" then
        FileUtil.purgeDir(folder)
    end
end

-- Returns true, or nil and an error text.
local function unpackZip(zip_path, target_folder)
    local archive = Archiver.Reader:new()
    if not archive:open(zip_path) then
        return nil, archive.err or "cannot open the ZIP"
    end
    local error_text
    for entry in archive:iterate() do
        if not archive:extractToPath(entry.path, target_folder .. "/" .. entry.path) then
            error_text = archive.err or ("cannot unpack " .. entry.path)
            break
        end
    end
    error_text = error_text or archive.err
    archive:close()
    if error_text then
        return nil, error_text
    end
    return true
end

local function hasRequiredFiles(folder)
    for _index, file_name in ipairs(REQUIRED_FILES) do
        if lfs.attributes(folder .. "/" .. file_name, "mode") ~= "file" then
            return false
        end
    end
    return true
end

-- Removes the downloaded ZIP, the unpacked update and the backup.
local function removeWorkFiles(plugin_folder)
    os.remove(buildSiblingPath(plugin_folder, ZIP_FILE_NAME))
    removeFolder(buildSiblingPath(plugin_folder, UNPACK_FOLDER_NAME))
    removeFolder(buildSiblingPath(plugin_folder, BACKUP_FOLDER_NAME))
end

-- Where the release ZIP is downloaded to: next to the plugin folder, so the swap stays on one disk.
function PluginInstaller.findZipPath(plugin_folder)
    return buildSiblingPath(plugin_folder, ZIP_FILE_NAME)
end

-- Unpacks the downloaded ZIP and checks that it holds a plugin; the ZIP is removed either way.
-- Returns true, or nil and an error text.
function PluginInstaller.prepareUpdate(plugin_folder)
    local zip_path = PluginInstaller.findZipPath(plugin_folder)
    local unpack_folder = buildSiblingPath(plugin_folder, UNPACK_FOLDER_NAME)
    removeFolder(unpack_folder)
    local is_called, is_unpacked, error_text = pcall(unpackZip, zip_path, unpack_folder)
    os.remove(zip_path)
    if not is_called then
        is_unpacked, error_text = nil, tostring(is_unpacked)
    elseif is_unpacked and not hasRequiredFiles(unpack_folder .. "/" .. ARCHIVE_ROOT_FOLDER) then
        is_unpacked, error_text = nil, "the ZIP holds no Fleuron plugin"
    end
    if not is_unpacked then
        removeFolder(unpack_folder)
        return nil, error_text
    end
    return true
end

-- Puts the prepared plugin in place of the installed one. Returns true, or nil and an error text.
-- A plugin folder that is a link (a development setup) is left alone: the swap would replace the link.
function PluginInstaller.installPreparedUpdate(plugin_folder)
    if lfs.symlinkattributes(plugin_folder, "mode") == "link" then
        removeWorkFiles(plugin_folder)
        return nil, "the plugin folder is a link; update the folder it points to"
    end
    local unpack_folder = buildSiblingPath(plugin_folder, UNPACK_FOLDER_NAME)
    local backup_folder = buildSiblingPath(plugin_folder, BACKUP_FOLDER_NAME)
    removeFolder(backup_folder)
    local is_backed_up, backup_error = os.rename(plugin_folder, backup_folder)
    if not is_backed_up then
        removeFolder(unpack_folder)
        return nil, tostring(backup_error)
    end
    local is_installed, install_error = os.rename(unpack_folder .. "/" .. ARCHIVE_ROOT_FOLDER, plugin_folder)
    if not is_installed then
        os.rename(backup_folder, plugin_folder)
        removeFolder(unpack_folder)
        return nil, tostring(install_error)
    end
    removeWorkFiles(plugin_folder)
    return true
end

return PluginInstaller
