-- Folders the plugin reads its own files from, found from this file's location (fleuron/core/) so they work
-- wherever the plugin is installed.
local FLEURON_FOLDER = debug.getinfo(1, "S").source:match("^@(.*[/\\])[^/\\]+[/\\]") or "./fleuron/"

local PluginPaths = {
    ORNAMENT_FOLDER = FLEURON_FOLDER .. "ornaments/",
    BORDER_FOLDER = FLEURON_FOLDER .. "borders/",
    LOCALE_FOLDER = FLEURON_FOLDER .. "locale/",
    ICON_FOLDER = FLEURON_FOLDER .. "icons/",
}

return PluginPaths
