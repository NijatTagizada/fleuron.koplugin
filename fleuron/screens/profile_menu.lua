-- The Ornaments window's profile menu, opened from the title bar or by holding a preset card: rename or delete a
-- custom profile. For a built-in preset or off both actions are shown disabled.
local T = require("ffi/util").template
local UIManager = require("ui/uimanager")
local CustomProfiles = require("fleuron/core/custom_profiles")
local ProfileCatalog = require("fleuron/core/profile_catalog")
local ProfileNameDialog = require("fleuron/screens/profile_name_dialog")
local UiTexts = require("fleuron/screens/ui_texts")
local PopupDialog = require("fleuron/widgets/popup_dialog")
local _ = require("fleuron_i18n").gettext

local ProfileMenu = {}

local DELETE_TEXT = _("Delete")

local function renameProfile(settings_store, profile, on_rename)
    ProfileNameDialog.show(_("Rename profile"), profile.name, function(name)
        CustomProfiles.renameProfile(settings_store, profile.id, name)
        on_rename()
    end)
end

local function confirmDelete(settings_store, profile, on_delete)
    UIManager:show(PopupDialog:new{
        title = T(_("Delete profile \"%1\"?"), profile.name),
        button_rows = {
            {
                { text = UiTexts.CANCEL },
                {
                    text = DELETE_TEXT,
                    callback = function()
                        CustomProfiles.deleteProfile(settings_store, profile.id)
                        on_delete()
                    end,
                },
            },
        },
    })
end

-- profile nil means off; on_rename() and on_delete() run after the change is saved.
function ProfileMenu.show(settings_store, profile, on_rename, on_delete)
    local is_custom_profile = ProfileCatalog.isCustomProfile(profile)
    UIManager:show(PopupDialog:new{
        title = ProfileCatalog.findDisplayName(profile),
        button_rows = {
            {
                {
                    text = _("Rename"),
                    is_enabled = is_custom_profile,
                    callback = function() renameProfile(settings_store, profile, on_rename) end,
                },
            },
            {
                {
                    text = DELETE_TEXT,
                    is_enabled = is_custom_profile,
                    callback = function() confirmDelete(settings_store, profile, on_delete) end,
                },
            },
        },
    })
end

return ProfileMenu
