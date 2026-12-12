-- Usage: cd into the plugin dir, then `lua tests/_test_fleuron_i18n.lua`.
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

local KOREADER_PREFIX = "koreader:"
local LOCALE_FOLDER = makeTemporaryFolder()
writeFile(LOCALE_FOLDER .. "es.po", 'msgid "Off"\nmsgstr "Apagado"\n')

package.loaded["fleuron/core/plugin_paths"] = { LOCALE_FOLDER = LOCALE_FOLDER }
package.loaded["gettext"] = function(message_id) return KOREADER_PREFIX .. message_id end
G_reader_settings = { readSetting = function(_settings, key) return key == "language" and "es" or nil end }
local I18n = dofile("fleuron_i18n.lua")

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

runTest("the plugin's own translation comes first", function()
    assertEqual(I18n.gettext("Off"), "Apagado")
end)

runTest("a text the plugin does not translate goes to KOReader's catalog", function()
    assertEqual(I18n.gettext("Cancel"), KOREADER_PREFIX .. "Cancel")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
