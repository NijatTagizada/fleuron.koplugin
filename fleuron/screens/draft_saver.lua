-- Saves a window's draft when the user taps Apply. An unchanged draft needs no saving; a changed custom profile is
-- saved over itself; a changed built-in preset or off becomes a new custom profile under a name the user gives.
-- A changed draft without any ornament is not saved.
local UIManager = require("ui/uimanager")
local CustomProfiles = require("fleuron/core/custom_profiles")
local ProfileNameDialog = require("fleuron/screens/profile_name_dialog")
local UiTexts = require("fleuron/screens/ui_texts")
local PopupDialog = require("fleuron/widgets/popup_dialog")
local _ = require("fleuron_i18n").gettext

local DraftSaver = {}

-- Calls on_saved(profile_id) with the profile to apply; not at all when nothing is saved.
function DraftSaver.saveDraft(settings_store, draft, on_saved)
    local profile_id = draft:getSourceProfileId()
    if not draft:isModified() then
        on_saved(profile_id)
    elseif not draft:hasOrnament() then
        UIManager:show(PopupDialog:new{
            title = _("Select at least one ornament."),
            button_rows = { { { text = UiTexts.OK } } },
        })
    elseif CustomProfiles.saveOrnaments(settings_store, profile_id, draft:copyOrnaments()) then
        on_saved(profile_id)
    else
        ProfileNameDialog.show(_("Save as profile"), "", function(name)
            on_saved(CustomProfiles.saveNewProfile(settings_store, name, draft:copyOrnaments()))
        end)
    end
end

return DraftSaver
