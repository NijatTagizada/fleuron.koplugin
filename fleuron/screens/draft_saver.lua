-- Saves a window's draft when the user taps Apply. An unchanged draft needs no saving; a changed custom profile is
-- saved over itself; a changed built-in preset or off becomes a new custom profile under a name the user gives.
-- So does the all-books profile changed for this book only, as saving over it would change the other books too.
local CustomProfiles = require("fleuron/core/custom_profiles")
local ProfileNameDialog = require("fleuron/screens/profile_name_dialog")
local _ = require("fleuron_i18n").gettext

local DraftSaver = {}

-- Calls on_saved(profile_id) with the profile to apply; not at all when the user gives no name.
function DraftSaver.saveDraft(settings_store, draft, is_for_all_books, on_saved)
    local profile_id = draft:getSourceProfileId()
    local is_kept_for_other_books = not is_for_all_books and settings_store:readAllBooksProfileId() == profile_id
    if not draft:isModified() then
        on_saved(profile_id)
    elseif not is_kept_for_other_books
        and CustomProfiles.saveOrnaments(settings_store, profile_id, draft:copyOrnaments()) then
        on_saved(profile_id)
    else
        ProfileNameDialog.show(_("Save as profile"), "", function(name)
            on_saved(CustomProfiles.saveNewProfile(settings_store, name, draft:copyOrnaments()))
        end)
    end
end

return DraftSaver
