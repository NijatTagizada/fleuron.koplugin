-- Usage: cd into the plugin dir, then `lua tests/_test_draft_saver.lua`.
local OFF_PROFILE_ID, CLASSIC_PROFILE_ID, CUSTOM_PROFILE_ID, NEW_PROFILE_ID = "off", "classic", "custom_1", "custom_2"
local SETTINGS_STORE = {}
local shown_widgets, name_dialog_calls, saved_changes, new_profiles

package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["ui/uimanager"] = {
    show = function(_uimanager, widget) table.insert(shown_widgets, widget) end,
}
package.loaded["fleuron/widgets/popup_dialog"] = { new = function(_dialog_class, options) return options end }
package.loaded["fleuron/screens/profile_name_dialog"] = {
    show = function(title, name, on_save)
        table.insert(name_dialog_calls, { title = title, name = name, on_save = on_save })
    end,
}
-- Like CustomProfiles, saves over a custom profile only.
package.loaded["fleuron/core/custom_profiles"] = {
    saveOrnaments = function(_settings_store, profile_id, ornaments)
        if profile_id ~= CUSTOM_PROFILE_ID then
            return false
        end
        table.insert(saved_changes, { profile_id = profile_id, ornaments = ornaments })
        return true
    end,
    saveNewProfile = function(_settings_store, name, ornaments)
        table.insert(new_profiles, { name = name, ornaments = ornaments })
        return NEW_PROFILE_ID
    end,
}
local DraftSaver = dofile("fleuron/screens/draft_saver.lua")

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

-- Saves a draft of the profile and returns the ids on_saved was called with.
local function saveDraft(profile_id, is_modified, has_ornament)
    shown_widgets, name_dialog_calls, saved_changes, new_profiles = {}, {}, {}, {}
    local draft = { ornaments = {} }
    function draft:getSourceProfileId() return profile_id end
    function draft:isModified() return is_modified end
    function draft:hasOrnament() return has_ornament end
    function draft:copyOrnaments() return self.ornaments end
    local saved_profile_ids = {}
    DraftSaver.saveDraft(SETTINGS_STORE, draft, function(saved_profile_id)
        table.insert(saved_profile_ids, saved_profile_id)
    end)
    return saved_profile_ids, draft
end

runTest("an unchanged draft needs no saving, even without ornaments", function()
    assertEqual(saveDraft(CLASSIC_PROFILE_ID, false, true)[1], CLASSIC_PROFILE_ID)
    assertEqual(saveDraft(OFF_PROFILE_ID, false, false)[1], OFF_PROFILE_ID)
    assertEqual(#saved_changes, 0)
    assertEqual(#shown_widgets, 0)
end)

runTest("a changed draft without any ornament is not saved and shows a warning", function()
    local saved_profile_ids = saveDraft(CUSTOM_PROFILE_ID, true, false)
    assertEqual(#saved_profile_ids, 0)
    assertEqual(#saved_changes, 0)
    assertEqual(shown_widgets[1].title, "Select at least one ornament.")
end)

runTest("a changed custom profile is saved over itself", function()
    local saved_profile_ids, draft = saveDraft(CUSTOM_PROFILE_ID, true, true)
    assertEqual(saved_changes[1].profile_id, CUSTOM_PROFILE_ID)
    assertEqual(saved_changes[1].ornaments, draft.ornaments)
    assertEqual(saved_profile_ids[1], CUSTOM_PROFILE_ID)
    assertEqual(#name_dialog_calls, 0)
end)

runTest("a changed preset or off asks for a name and becomes a new profile", function()
    for _index, profile_id in ipairs({ CLASSIC_PROFILE_ID, OFF_PROFILE_ID }) do
        local saved_profile_ids, draft = saveDraft(profile_id, true, true)
        assertEqual(#saved_profile_ids, 0, "before the name:")
        assertEqual(name_dialog_calls[1].title, "Save as profile")
        assertEqual(name_dialog_calls[1].name, "")
        name_dialog_calls[1].on_save("Mine")
        assertEqual(new_profiles[1].name, "Mine")
        assertEqual(new_profiles[1].ornaments, draft.ornaments)
        assertEqual(saved_profile_ids[1], NEW_PROFILE_ID)
    end
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
