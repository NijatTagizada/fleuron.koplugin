-- The Ornaments window: the Presets · Gallery · Layout tabs, with the profile menu in the title bar.
-- Deleting a profile from the profile menu calls on_profile_delete() so the book re-renders at once; the draft keeps
-- its choice, or becomes off when its own profile was deleted.
local GalleryTab = require("fleuron/screens/gallery_tab")
local LayoutTab = require("fleuron/screens/layout_tab")
local OrnamentRole = require("fleuron/core/ornament_role")
local PresetsTab = require("fleuron/screens/presets_tab")
local ProfileCatalog = require("fleuron/core/profile_catalog")
local ProfileMenu = require("fleuron/screens/profile_menu")
local UiTexts = require("fleuron/screens/ui_texts")
local ProfileWindow = require("fleuron/widgets/profile_window")
local _ = require("fleuron_i18n").gettext

local PRESETS_TAB_INDEX, GALLERY_TAB_INDEX = 1, 2

local OrnamentsWindow = ProfileWindow:extend{
    tab_titles = { _("Presets"), UiTexts.GALLERY, UiTexts.LAYOUT },
    selected_role = OrnamentRole.HEADPIECE,
    on_profile_delete = nil,
}

function OrnamentsWindow:init()
    self:reloadProfiles()
    ProfileWindow.init(self)
end

function OrnamentsWindow:reloadProfiles()
    local custom_profiles = self.settings_store:readCustomProfiles()
    self.ordered_profiles, self.profiles_by_id = ProfileCatalog.collectProfiles(custom_profiles)
end

function OrnamentsWindow:buildTabContent()
    if self.selected_tab_index == PRESETS_TAB_INDEX then
        return PresetsTab:new(self:buildTabOptions{
            ordered_profiles = self.ordered_profiles,
            on_profile_hold = function(profile) self:showProfileMenu(profile) end,
        })
    end
    if self.selected_tab_index == GALLERY_TAB_INDEX then
        return GalleryTab:new(self:buildTabOptions(self:buildGalleryOptions()))
    end
    return LayoutTab:new(self:buildTabOptions{})
end

function OrnamentsWindow:showTitleMenu()
    self:showProfileMenu(self.profiles_by_id[self.draft:getSourceProfileId()])
end

-- profile nil means off.
function OrnamentsWindow:showProfileMenu(profile)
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

return OrnamentsWindow
