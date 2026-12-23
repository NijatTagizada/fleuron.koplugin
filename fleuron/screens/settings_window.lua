-- Fleuron's settings window: the Presets · Gallery · Layout tabs, with the profile menu in the title bar.
-- Deleting a profile from the profile menu calls on_profile_delete() so the book re-renders at once; the draft keeps
-- its choice, or becomes off when its own profile was deleted.
local GalleryTab = require("fleuron/screens/gallery_tab")
local LayoutTab = require("fleuron/screens/layout_tab")
local OrnamentCategories = require("fleuron/core/ornament_categories")
local OrnamentRole = require("fleuron/core/ornament_role")
local PresetsTab = require("fleuron/screens/presets_tab")
local ProfileCatalog = require("fleuron/core/profile_catalog")
local ProfileMenu = require("fleuron/screens/profile_menu")
local UiTexts = require("fleuron/screens/ui_texts")
local ProfileWindow = require("fleuron/widgets/profile_window")
local _ = require("fleuron_i18n").gettext

local PRESETS_TAB_INDEX, GALLERY_TAB_INDEX = 1, 2

local SettingsWindow = ProfileWindow:extend{
    tab_titles = { UiTexts.PRESETS, _("Gallery"), _("Layout") },
    on_profile_delete = nil,
}

function SettingsWindow:init()
    self:reloadProfiles()
    self.selected_role = OrnamentRole.HEADPIECE
    self.selected_category_id = OrnamentCategories.ALL
    ProfileWindow.init(self)
end

function SettingsWindow:reloadProfiles()
    self.ordered_profiles, self.profiles_by_id = ProfileCatalog.collectProfiles(self.settings_store:readCustomProfiles())
end

-- Options of the tabs that edit one role; they share the chosen role.
function SettingsWindow:buildRoleTabOptions()
    return self:buildTabOptions{
        focus_role = self.selected_role,
        on_role_change = function(role) self.selected_role = role end,
    }
end

function SettingsWindow:buildTabContent()
    if self.selected_tab_index == PRESETS_TAB_INDEX then
        return PresetsTab:new(self:buildTabOptions{
            ordered_profiles = self.ordered_profiles,
            on_profile_hold = function(profile) self:showProfileMenu(profile) end,
        })
    end
    if self.selected_tab_index == GALLERY_TAB_INDEX then
        local gallery_options = self:buildRoleTabOptions()
        gallery_options.is_preview_shown = self.settings_store:readIsGalleryPreviewShown()
        gallery_options.category_id = self.selected_category_id
        gallery_options.on_category_change = function(category_id) self.selected_category_id = category_id end
        return GalleryTab:new(gallery_options)
    end
    return LayoutTab:new(self:buildRoleTabOptions())
end

function SettingsWindow:showTitleMenu()
    self:showProfileMenu(self.profiles_by_id[self.draft:getSourceProfileId()])
end

-- profile nil means off.
function SettingsWindow:showProfileMenu(profile)
    local function showChangedProfiles()
        self:reloadProfiles()
        self:redraw()
    end
    ProfileMenu.show(self.settings_store, profile, showChangedProfiles, function()
        self.on_profile_delete()
        if profile.id == self.draft:getSourceProfileId() then
            self.draft:chooseProfile(nil)
        end
        showChangedProfiles()
    end)
end

return SettingsWindow
