-- Translates Fleuron's texts: the plugin's own fleuron/locale/<language>.po first, then KOReader's catalog,
-- then the English text itself. The language is read once; KOReader asks for a restart when it changes.
local PluginPaths = require("fleuron/core/plugin_paths")
local TranslationCatalog = require("fleuron/core/translation_catalog")
local koreaderGettext = require("gettext")

local translations = TranslationCatalog.loadTranslations(PluginPaths.LOCALE_FOLDER,
    G_reader_settings:readSetting("language"))

local I18n = {}

function I18n.gettext(message_id)
    return translations[message_id] or koreaderGettext(message_id)
end

return I18n
