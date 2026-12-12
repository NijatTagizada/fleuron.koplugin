-- Finds and reads the plugin's translation file for KOReader's UI language: fleuron/locale/<language>.po.
-- The full code wins over the bare language ("pt_BR.po" before "pt.po"); "pt-BR" is read as "pt_BR".
local FileReader = require("fleuron/core/file_reader")
local PoParser = require("fleuron/core/po_parser")
local ValueTypes = require("fleuron/core/value_types")

local TranslationCatalog = {}

local PO_EXTENSION = ".po"

-- Language codes to try, most specific first.
function TranslationCatalog.listCandidateCodes(language)
    if not ValueTypes.isNonEmptyString(language) then
        return {}
    end
    local full_code = language:gsub("%-", "_")
    local base_code = full_code:match("^([%a]+)")
    if base_code and base_code ~= full_code then
        return { full_code, base_code }
    end
    return { full_code }
end

-- Returns { [msgid] = msgstr } for the language, or {} when there is no translation file.
function TranslationCatalog.loadTranslations(locale_folder, language)
    for _index, language_code in ipairs(TranslationCatalog.listCandidateCodes(language)) do
        local po_text = FileReader.readFile(locale_folder .. language_code .. PO_EXTENSION)
        if po_text then
            return PoParser.parse(po_text)
        end
    end
    return {}
end

return TranslationCatalog
