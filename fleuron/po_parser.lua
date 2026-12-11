-- Reads gettext .po text into a msgid -> msgstr table.
-- Handles comments, strings split over several quoted lines and the escapes \n \t \" \\. The header entry
-- (empty msgid) and untranslated entries (empty msgstr) are left out, so they fall back to English.
-- Plural forms (msgid_plural) are not read; Fleuron has no plural texts.
local PoParser = {}

local ESCAPED_CHARACTERS = { n = "\n", t = "\t", ['"'] = '"', ["\\"] = "\\" }

local function unescape(quoted_text)
    return (quoted_text:gsub("\\(.)", function(escaped) return ESCAPED_CHARACTERS[escaped] or escaped end))
end

-- Returns { [msgid] = msgstr }.
function PoParser.parse(po_text)
    local translations = {}
    local message_id, translated_text
    local open_field
    local function storeEntry()
        if message_id and message_id ~= "" and translated_text and translated_text ~= "" then
            translations[message_id] = translated_text
        end
        message_id, translated_text, open_field = nil, nil, nil
    end
    for line in (po_text .. "\n"):gmatch("([^\n]*)\n") do
        local trimmed_line = line:match("^%s*(.-)%s*$")
        local message_id_text = trimmed_line:match('^msgid%s+"(.*)"$')
        local translated_line = trimmed_line:match('^msgstr%s+"(.*)"$')
        local continued_text = trimmed_line:match('^"(.*)"$')
        if message_id_text then
            storeEntry()
            message_id, open_field = unescape(message_id_text), "message_id"
        elseif translated_line then
            translated_text, open_field = unescape(translated_line), "translated_text"
        elseif continued_text and open_field == "message_id" then
            message_id = message_id .. unescape(continued_text)
        elseif continued_text and open_field == "translated_text" then
            translated_text = translated_text .. unescape(continued_text)
        elseif trimmed_line == "" or trimmed_line:match("^#") then
            storeEntry()
        end
    end
    storeEntry()
    return translations
end

return PoParser
