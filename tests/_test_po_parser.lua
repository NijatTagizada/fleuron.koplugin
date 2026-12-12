-- Usage: cd into the plugin dir, then `lua tests/_test_po_parser.lua`.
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

runTest("simple entries become msgid -> msgstr", function()
    local translations = PoParser.parse('msgid "Off"\nmsgstr "Apagado"\n\nmsgid "Gallery"\nmsgstr "Galería"\n')
    assertEqual(translations["Off"], "Apagado")
    assertEqual(translations["Gallery"], "Galería")
end)

runTest("header, comments and untranslated entries are left out", function()
    local translations = PoParser.parse(table.concat({
        'msgid ""', 'msgstr "Content-Type: text/plain; charset=UTF-8\\n"', "",
        "# translator comment", 'msgid "Layout"', 'msgstr ""',
    }, "\n"))
    assertEqual(translations[""], nil)
    assertEqual(translations["Layout"], nil)
end)

runTest("strings split over several quoted lines are joined", function()
    local translations = PoParser.parse(table.concat({
        'msgid ""', '"Adds printer\'s "', '"ornaments"', 'msgstr ""', '"Añade "', '"ornamentos"',
    }, "\n"))
    assertEqual(translations["Adds printer's ornaments"], "Añade ornamentos")
end)

runTest("escapes are decoded", function()
    local translations = PoParser.parse('msgid "Say \\"hi\\"\\n"\nmsgstr "Di \\"hola\\"\\n"')
    assertEqual(translations['Say "hi"\n'], 'Di "hola"\n')
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
