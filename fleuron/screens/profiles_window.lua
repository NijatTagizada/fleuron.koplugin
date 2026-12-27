-- The Profiles window: chooses the profile the book shows, with the profile menu in the title bar.
-- Deleting a profile calls on_profile_delete() so the book re-renders at once; the window keeps its choice, or takes
-- what the book shows now when the chosen profile was deleted. A duplicate becomes the window's choice.
local ProfileCatalog = require("fleuron/core/profile_catalog")
local ProfileMenu = require("fleuron/screens/profile_menu")
local ProfilesTab = require("fleuron/screens/profiles_tab")
local ProfileWindow = require("fleuron/widgets/profile_window")

local ProfilesWindow = ProfileWindow:extend{
    on_profile_delete = nil,
}

function ProfilesWindow:init()
    self:reloadProfiles()
    ProfileWindow.init(self)
end

function ProfilesWindow:reloadProfiles()
    local custom_profiles = self.settings_store:readCustomProfiles()
    self.ordered_profiles, self.profiles_by_id = ProfileCatalog.collectProfiles(custom_profiles)
end

function ProfilesWindow:buildTabContent()
    self.profiles_tab = ProfilesTab:new(self:buildTabOptions{
        ordered_profiles = self.ordered_profiles,
        page_number = self.kept_page_number,
        on_profile_hold = function(profile) self:showProfileMenu(profile) end,
    })
    return self.profiles_tab
end

function ProfilesWindow:showTitleMenu()
    self:showProfileMenu(self.profiles_by_id[self.draft:getSourceProfileId()])
end

-- profile nil means off.
function ProfilesWindow:showProfileMenu(profile)
    -- Stays on the page shown, or opens the chosen profile's page after changeChoice().
    local function showChangedProfiles(changeChoice)
        self:reloadProfiles()
        if changeChoice then
            changeChoice()
        else
            self.kept_page_number = self.profiles_tab.page_number
        end
        self:redraw()
        self.kept_page_number = nil
    end
    ProfileMenu.show(self.settings_store, profile, {
        on_rename = showChangedProfiles,
        on_duplicate = function(new_profile_id)
            showChangedProfiles(function() self.draft:chooseProfile(self.profiles_by_id[new_profile_id]) end)
        end,
        on_delete = function()
            self.on_profile_delete()
            local is_chosen = profile.id == self.draft:getSourceProfileId()
            showChangedProfiles(is_chosen and function() self:startFromActiveChoice() end)
        end,
    })
end

return ProfilesWindow
