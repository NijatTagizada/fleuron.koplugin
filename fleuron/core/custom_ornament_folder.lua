-- The folders where the user puts their own ornaments (PNG or JPG), and the ids of the images in them: one folder for
-- the headpieces and tailpieces, one for the page corners.
-- They are in KOReader's settings, not in the plugin folder, which an update replaces. An id is "custom_" and the
-- file name in hex, so every file name gives its own id and the file name is read back from the id.
local DataStorage = require("datastorage")
local FileReader = require("fleuron/core/file_reader")
local PluginLogger = require("fleuron/core/plugin_logger")
local PluginPaths = require("fleuron/core/plugin_paths")
local ValueTypes = require("fleuron/core/value_types")
local lfs = require("libs/libkoreader-lfs")
local util = require("util")

local CustomOrnamentFolder = {}
CustomOrnamentFolder.__index = CustomOrnamentFolder

local PARENT_FOLDER = DataStorage:getSettingsDir() .. "/fleuron/"
local ID_PREFIX = "custom_"
local IMAGE_EXTENSIONS = { PluginPaths.PNG_EXTENSION, ".jpg", ".jpeg" }
local PNG_SIGNATURE = "\137PNG\r\n\26\n"
local JPG_SIGNATURE = "\255\216"

local function hasImageExtension(file_name)
    local lower_file_name = file_name:lower()
    for _index, extension in ipairs(IMAGE_EXTENSIONS) do
        if lower_file_name:sub(-#extension) == extension then
            return true
        end
    end
    return false
end

-- False for a broken file: KOReader would draw a placeholder in its place.
local function hasImageSignature(file_path)
    local first_bytes = FileReader.readFile(file_path, #PNG_SIGNATURE)
    return first_bytes ~= nil
        and (first_bytes == PNG_SIGNATURE or first_bytes:sub(1, #JPG_SIGNATURE) == JPG_SIGNATURE)
end

-- Hidden files are skipped: macOS writes a "._<name>" copy next to every file it puts on an e-reader.
function CustomOrnamentFolder:isImageFile(file_name)
    return file_name:sub(1, 1) ~= "."
        and not file_name:find("/", 1, true)
        and hasImageExtension(file_name)
        and lfs.attributes(self.path .. file_name, "mode") == "file"
        and hasImageSignature(self.path .. file_name)
end

local function encodeHex(text)
    return (text:gsub(".", function(character) return string.format("%02x", character:byte()) end))
end

local function decodeHex(hex_text)
    return (hex_text:gsub("%x%x", function(hex_pair) return string.char(tonumber(hex_pair, 16)) end))
end

function CustomOrnamentFolder:createFolder()
    local is_created, error_message = util.makePath(self.path)
    if not is_created then
        PluginLogger.warn("cannot create the folder", self.path, error_message)
    end
end

-- File name read back from a custom ornament id, or nil when the id is not a custom one.
local function decodeFileName(ornament_id)
    if not ValueTypes.isString(ornament_id) then
        return nil
    end
    local hex_file_name = ornament_id:match("^" .. ID_PREFIX .. "(%x+)$")
    return hex_file_name and decodeHex(hex_file_name)
end

-- Path of the custom ornament's image, or nil when the id is not a custom one or its file is missing or broken.
function CustomOrnamentFolder:findImagePath(ornament_id)
    local file_name = decodeFileName(ornament_id)
    if not file_name or not self:isImageFile(file_name) then
        return nil
    end
    return self.path .. file_name
end

-- File name without its extension, or nil when the id is not a custom one.
function CustomOrnamentFolder:findDisplayName(ornament_id)
    local file_name = decodeFileName(ornament_id)
    return file_name and file_name:match("^(.+)%.[^.]+$")
end

-- Ids of the images in the folder, sorted by file name; empty when the folder is missing.
function CustomOrnamentFolder:listOrnamentIds()
    local ornament_ids = {}
    if lfs.attributes(self.path, "mode") ~= "directory" then
        return ornament_ids
    end
    for file_name in lfs.dir(self.path) do
        if self:isImageFile(file_name) then
            table.insert(ornament_ids, ID_PREFIX .. encodeHex(file_name))
        end
    end
    table.sort(ornament_ids)
    return ornament_ids
end

-- A new list: the ids of the images in the folder, then the built-in ones.
function CustomOrnamentFolder:listWithBuiltinIds(builtin_ids)
    local ornament_ids = self:listOrnamentIds()
    for _index, builtin_id in ipairs(builtin_ids) do
        table.insert(ornament_ids, builtin_id)
    end
    return ornament_ids
end

local function newFolder(folder_name)
    return setmetatable({ path = PARENT_FOLDER .. folder_name .. "/" }, CustomOrnamentFolder)
end

return {
    ORNAMENTS = newFolder("ornaments"),
    CORNERS = newFolder("corners"),
}
