-- Folders the plugin reads its own files from, and the extension of its images. The folders are found from this file's
-- location (fleuron/core/), so they work wherever the plugin is installed.
local FLEURON_FOLDER = debug.getinfo(1, "S").source:match("^@(.*[/\\])[^/\\]+[/\\]") or "./fleuron/"

local ICON_FOLDER = FLEURON_FOLDER .. "icons/"

local PluginPaths = {
    PNG_EXTENSION = ".png",
    ORNAMENT_FOLDER = FLEURON_FOLDER .. "ornaments/",
    FRAME_FOLDER = FLEURON_FOLDER .. "frames/",
    SMALL_FRAME_FOLDER = FLEURON_FOLDER .. "small_frames/",
    CORNER_FOLDER = FLEURON_FOLDER .. "corners/",
    LOCALE_FOLDER = FLEURON_FOLDER .. "locale/",
}

-- icon_name: an icon's file name without ".svg".
function PluginPaths.buildIconPath(icon_name)
    return ICON_FOLDER .. icon_name .. ".svg"
end

return PluginPaths
