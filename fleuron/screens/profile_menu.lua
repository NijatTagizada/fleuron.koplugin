-- The profile menu, opened from the title bar or by holding a profile's card: rename, duplicate or delete a profile.
-- A built-in preset can only be duplicated; for off every action is shown disabled.
local T = require("ffi/util").template
local UIManager = require("ui/uimanager")
local CustomProfiles = require("fleuron/core/custom_profiles")
local ProfileCatalog = require("fleuron/core/profile_catalog")
local ProfileDraft = require("fleuron/core/profile_draft")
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

local function duplicateProfile(settings_store, profile, on_duplicate)
    ProfileNameDialog.show(_("Duplicate profile"), "", function(name)
        on_duplicate(CustomProfiles.saveNewProfile(settings_store, name, ProfileDraft.new(profile):copyOrnaments()))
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

-- profile nil means off. menu_callbacks: on_rename(), on_duplicate(new_profile_id) and on_delete(), run after the
-- change is saved.
function ProfileMenu.show(settings_store, profile, menu_callbacks)
    local is_custom_profile = ProfileCatalog.isCustomProfile(profile)
    UIManager:show(PopupDialog:new{
        title = ProfileCatalog.findDisplayName(profile),
        button_rows = {
            {
                {
                    text = _("Rename"),
                    icon_name = "rename",
                    is_enabled = is_custom_profile,
                    callback = function() renameProfile(settings_store, profile, menu_callbacks.on_rename) end,
                },
            },
            {
                {
                    text = _("Duplicate"),
                    icon_name = "duplicate",
                    is_enabled = profile ~= nil,
                    callback = function()
                        duplicateProfile(settings_store, profile, menu_callbacks.on_duplicate)
                    end,
                },
            },
            {
                {
                    text = DELETE_TEXT,
                    icon_name = "delete",
                    is_enabled = is_custom_profile,
                    callback = function() confirmDelete(settings_store, profile, menu_callbacks.on_delete) end,
                },
            },
        },
    })
end

return ProfileMenu
