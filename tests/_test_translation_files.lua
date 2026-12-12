-- Usage: cd into the plugin dir, then `lua tests/_test_translation_files.lua`.
-- Checks fleuron/locale: the template matches the _() texts in the code, and every .po translates each of them.
local LOCALE_FOLDER = "fleuron/locale/"
local TEMPLATE_PATH = LOCALE_FOLDER .. "fleuron.pot"
local CODE_FILE_LIST_COMMAND = "ls _meta.lua main.lua fleuron_i18n.lua; find fleuron -name '*.lua'"
local PO_FILE_LIST_COMMAND = "ls " .. LOCALE_FOLDER .. "*.po"
local ESCAPED_CHARACTERS = { n = "\n", t = "\t", ['"'] = '"', ["\\"] = "\\" }
package.loaded["fleuron/core/plugin_logger"] = { warn = function() end }
local PoParser = dofile("fleuron/core/po_parser.lua")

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

local function readFile(path)
    local file = assert(io.open(path, "r"))
    local text = file:read("*a")
    file:close()
    return text
end

local function listFiles(command)
    local paths = {}
    local listing = assert(io.popen(command))
    for path in listing:lines() do
        table.insert(paths, path)
    end
    listing:close()
    return paths
end

local function unescape(text)
    return (text:gsub("\\(.)", function(character) return ESCAPED_CHARACTERS[character] or ("\\" .. character) end))
end

-- The text of every _("...") call in the Lua source, as a set.
local function collectGettextTexts(source, texts)
    local search_start = 1
    while true do
        local call_start, text_start = source:find('_%("', search_start)
        if not call_start then
            return
        end
        local previous_character = call_start > 1 and source:sub(call_start - 1, call_start - 1) or ""
        local text_end = text_start + 1
        while source:sub(text_end, text_end) ~= '"' do
            text_end = text_end + (source:sub(text_end, text_end) == "\\" and 2 or 1)
        end
        if not previous_character:match("[%w_.:]") then
            texts[unescape(source:sub(text_start + 1, text_end - 1))] = true
        end
        search_start = text_end + 1
    end
end

local function collectCodeTexts()
    local texts = {}
    for _index, path in ipairs(listFiles(CODE_FILE_LIST_COMMAND)) do
        collectGettextTexts(readFile(path), texts)
    end
    return texts
end

-- The template's msgids as a set, without the header entry.
local function readTemplateTexts()
    local texts = {}
    for line in readFile(TEMPLATE_PATH):gmatch("[^\n]+") do
        local message = line:match('^msgid "(.+)"$')
        if message then
            texts[unescape(message)] = true
        end
    end
    return texts
end

local function collectPlaceholders(text)
    local placeholders = {}
    for placeholder in text:gmatch("%%%d") do
        placeholders[placeholder] = true
    end
    return placeholders
end

-- Every key of first_set that second_set lacks, sorted, as one line.
local function listMissingKeys(first_set, second_set)
    local missing_keys = {}
    for key in pairs(first_set) do
        if not second_set[key] then
            table.insert(missing_keys, key)
        end
    end
    table.sort(missing_keys)
    return table.concat(missing_keys, " | ")
end

local template_texts = readTemplateTexts()

runTest("the template has every _() text of the code and nothing else", function()
    local code_texts = collectCodeTexts()
    assertEqual(listMissingKeys(code_texts, template_texts), "", "not in fleuron.pot (run tools/check_po.py):")
    assertEqual(listMissingKeys(template_texts, code_texts), "", "no longer in the code (run tools/check_po.py):")
end)

runTest("there is at least one translation file", function()
    assertEqual(#listFiles(PO_FILE_LIST_COMMAND) > 0, true)
end)

for _index, po_path in ipairs(listFiles(PO_FILE_LIST_COMMAND)) do
    local translations = PoParser.parse(readFile(po_path))

    runTest(po_path .. " translates every template text, none left empty, nothing extra", function()
        assertEqual(listMissingKeys(template_texts, translations), "", "missing or empty:")
        assertEqual(listMissingKeys(translations, template_texts), "", "not in the template:")
    end)

    runTest(po_path .. " keeps the placeholders of each text", function()
        for message, translation in pairs(translations) do
            local message_placeholders = collectPlaceholders(message)
            local translation_placeholders = collectPlaceholders(translation)
            assertEqual(listMissingKeys(message_placeholders, translation_placeholders), "", message .. " lost:")
            assertEqual(listMissingKeys(translation_placeholders, message_placeholders), "", message .. " added:")
        end
    end)
end

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
