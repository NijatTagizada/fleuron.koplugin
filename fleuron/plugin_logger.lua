-- Writes Fleuron's warnings to KOReader's log, each starting with the plugin's name so they are easy to find.
local logger = require("logger")

local PluginLogger = {}

local LOG_PREFIX = "Fleuron:"

function PluginLogger.warn(...)
    logger.warn(LOG_PREFIX, ...)
end

return PluginLogger
