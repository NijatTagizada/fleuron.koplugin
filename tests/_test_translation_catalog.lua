-- Usage: cd into the plugin dir, then `lua tests/_test_translation_catalog.lua`.
local TranslationCatalog = dofile("fleuron/core/translation_catalog.lua")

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
-- An empty folder for this run's translation files.
local function makeTemporaryFolder()
    local folder_path = os.tmpname()
    os.remove(folder_path)
    os.execute('mkdir -p "' .. folder_path .. '"')
    return folder_path .. "/"
end

local function writeFile(file_path, file_content)
    local file = assert(io.open(file_path, "w"))
    file:write(file_content)
    file:close()
end

local SPANISH_PO = 'msgid "Off"\nmsgstr "Apagado"\n'
local BRAZILIAN_PO = 'msgid "Off"\nmsgstr "Desligado"\n'
local PORTUGUESE_PO = 'msgid "Off"\nmsgstr "Desativado"\n'

runTest("full code is tried before the bare language", function()
    assertEqual(table.concat(TranslationCatalog.listCandidateCodes("pt_BR"), ","), "pt_BR,pt")
    assertEqual(table.concat(TranslationCatalog.listCandidateCodes("pt-BR"), ","), "pt_BR,pt")
    assertEqual(table.concat(TranslationCatalog.listCandidateCodes("es"), ","), "es")
    assertEqual(#TranslationCatalog.listCandidateCodes(nil), 0)
end)

runTest("the language's own file is read", function()
    local locale_folder = makeTemporaryFolder()
    writeFile(locale_folder .. "es.po", SPANISH_PO)
    assertEqual(TranslationCatalog.loadTranslations(locale_folder, "es")["Off"], "Apagado")
end)

runTest("a region file wins, the bare language is the fallback", function()
    local locale_folder = makeTemporaryFolder()
    writeFile(locale_folder .. "pt_BR.po", BRAZILIAN_PO)
    writeFile(locale_folder .. "pt.po", PORTUGUESE_PO)
    assertEqual(TranslationCatalog.loadTranslations(locale_folder, "pt_BR")["Off"], "Desligado")
    assertEqual(TranslationCatalog.loadTranslations(locale_folder, "pt_PT")["Off"], "Desativado")
end)

runTest("a language without a file gives no translations", function()
    assertEqual(next(TranslationCatalog.loadTranslations(makeTemporaryFolder(), "ru")), nil)
    assertEqual(next(TranslationCatalog.loadTranslations(makeTemporaryFolder(), nil)), nil)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
