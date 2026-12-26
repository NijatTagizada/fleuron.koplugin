-- Folders the plugin reads its own files from, and the extension of its images. The folders are found from this file's
-- location (fleuron/core/), so they work wherever the plugin is installed.
local FLEURON_FOLDER = debug.getinfo(1, "S").source:match("^@(.*[/\\])[^/\\]+[/\\]") or "./fleuron/"

local PluginPaths = {
    PNG_EXTENSION = ".png",
    FLEURON_FOLDER = FLEURON_FOLDER,
    ORNAMENT_FOLDER = FLEURON_FOLDER .. "ornaments/",
    FRAME_FOLDER = FLEURON_FOLDER .. "frames/",
    SMALL_FRAME_FOLDER = FLEURON_FOLDER .. "small_frames/",
    CORNER_FOLDER = FLEURON_FOLDER .. "corners/",
    LOCALE_FOLDER = FLEURON_FOLDER .. "locale/",
    ICON_FOLDER = FLEURON_FOLDER .. "icons/",
}

return PluginPaths
