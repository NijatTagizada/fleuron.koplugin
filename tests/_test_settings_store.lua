-- Usage: cd into the plugin dir, then `lua tests/_test_settings_store.lua`.
local SettingsStore = dofile("fleuron/core/settings_store.lua")

local GLOBAL_SETTINGS_KEY = "fleuron"
local ALL_BOOKS_PROFILE_ID = "modern"
local BOOK_PROFILE_ID = "poetry"
local MY_PROFILE_ID = "my_profile"
local MY_PROFILE_NAME = "My profile"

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

-- Mimics KOReader's LuaSettings/DocSettings: readSetting, saveSetting, delSetting on a plain table.
local function buildFakeSettings(initial_values)
    local stored_values = initial_values or {}
    return {
        stored_values = stored_values,
        readSetting = function(_settings, key) return stored_values[key] end,
        saveSetting = function(_settings, key, value) stored_values[key] = value end,
        delSetting = function(_settings, key) stored_values[key] = nil end,
    }
end

runTest("fresh install has no choices and no custom profiles", function()
    local store = SettingsStore.new(buildFakeSettings(), buildFakeSettings())
    assertEqual(store:readAllBooksProfileId(), nil)
    assertEqual(store:readBookProfileId(), nil)
    assertEqual(next(store:readCustomProfiles()), nil)
end)

runTest("all books choice is saved in the global settings", function()
    local global_settings = buildFakeSettings()
    local book_settings = buildFakeSettings()
    SettingsStore.new(global_settings, book_settings):saveAllBooksProfileId(ALL_BOOKS_PROFILE_ID)
    assertEqual(SettingsStore.new(global_settings, buildFakeSettings()):readAllBooksProfileId(), ALL_BOOKS_PROFILE_ID)
    assertEqual(next(book_settings.stored_values), nil)
end)

runTest("book choice is saved only in the book settings", function()
    local global_settings = buildFakeSettings()
    local first_book_settings = buildFakeSettings()
    SettingsStore.new(global_settings, first_book_settings):saveBookProfileId(BOOK_PROFILE_ID)
    assertEqual(SettingsStore.new(global_settings, first_book_settings):readBookProfileId(), BOOK_PROFILE_ID)
    assertEqual(SettingsStore.new(global_settings, buildFakeSettings()):readBookProfileId(), nil)
    assertEqual(next(global_settings.stored_values), nil)
end)

runTest("same as all books removes the book entry", function()
    local book_settings = buildFakeSettings()
    local store = SettingsStore.new(buildFakeSettings(), book_settings)
    store:saveBookProfileId(BOOK_PROFILE_ID)
    store:saveBookProfileId(nil)
    assertEqual(store:readBookProfileId(), nil)
    assertEqual(next(book_settings.stored_values), nil)
end)

runTest("custom profiles and all books choice do not overwrite each other", function()
    local store = SettingsStore.new(buildFakeSettings(), buildFakeSettings())
    store:saveCustomProfiles({ [MY_PROFILE_ID] = { name = MY_PROFILE_NAME } })
    store:saveAllBooksProfileId(MY_PROFILE_ID)
    assertEqual(store:readCustomProfiles()[MY_PROFILE_ID].name, MY_PROFILE_NAME)
    store:saveCustomProfiles({})
    assertEqual(store:readAllBooksProfileId(), MY_PROFILE_ID)
end)

runTest("broken stored values read as empty", function()
    local store = SettingsStore.new(buildFakeSettings({ [GLOBAL_SETTINGS_KEY] = "broken" }), buildFakeSettings())
    assertEqual(store:readAllBooksProfileId(), nil)
    assertEqual(next(store:readCustomProfiles()), nil)
    local store_with_bad_profiles = SettingsStore.new(buildFakeSettings({ [GLOBAL_SETTINGS_KEY] = { custom_profiles = 5 } }), buildFakeSettings())
    assertEqual(next(store_with_bad_profiles:readCustomProfiles()), nil)
end)

runTest("chapter list is kept per book; unscanned and broken read as nil", function()
    local book_settings = buildFakeSettings()
    local store = SettingsStore.new(buildFakeSettings(), book_settings)
    assertEqual(store:readBookChapters(), nil)
    store:saveBookChapters({ { start_selector = "DocFragment:nth-of-type(2) > body", fragment_index = 2 } })
    assertEqual(store:readBookChapters()[1].fragment_index, 2)
    store:saveBookChapters({})
    assertEqual(#store:readBookChapters(), 0)
    assertEqual(SettingsStore.new(buildFakeSettings(), buildFakeSettings({ fleuron_chapters = "broken" })):readBookChapters(), nil)
end)

runTest("gallery preview is shown until turned off, and kept for all books", function()
    local global_settings = buildFakeSettings()
    local store = SettingsStore.new(global_settings, buildFakeSettings())
    assertEqual(store:readIsGalleryPreviewShown(), true)
    store:saveIsGalleryPreviewShown(false)
    assertEqual(SettingsStore.new(global_settings, buildFakeSettings()):readIsGalleryPreviewShown(), false)
    store:saveIsGalleryPreviewShown(true)
    assertEqual(store:readIsGalleryPreviewShown(), true)
end)

runTest("broken gallery preview value reads as shown", function()
    local store = SettingsStore.new(buildFakeSettings({ [GLOBAL_SETTINGS_KEY] = { is_gallery_preview_shown = "no" } }),
        buildFakeSettings())
    assertEqual(store:readIsGalleryPreviewShown(), true)
end)

runTest("TOC signature is saved with the chapter list", function()
    local store = SettingsStore.new(buildFakeSettings(), buildFakeSettings())
    assertEqual(store:readBookTocSignature(), nil)
    store:saveBookChapters({}, "signature")
    assertEqual(store:readBookTocSignature(), "signature")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
