-- Base of the Ornaments, Frame and Corners windows: ProfileWindow with the Gallery · Layout tabs for one part of the
-- profile, whose name the title shows. A window sets gallery_tab_class and layout_tab_class.
local T = require("ffi/util").template
local ActiveChoice = require("fleuron/core/active_choice")
local ProfileCatalog = require("fleuron/core/profile_catalog")
local UiTexts = require("fleuron/screens/ui_texts")
local ProfileWindow = require("fleuron/widgets/profile_window")

local GALLERY_TAB_INDEX = 1

local DecorationWindow = ProfileWindow:extend{
    tab_titles = { UiTexts.GALLERY, UiTexts.LAYOUT },
    gallery_tab_class = nil,
    layout_tab_class = nil,
}

function DecorationWindow:init()
    local active_profile = ActiveChoice.resolve(self.settings_store)
    self.title = T(UiTexts.NAME_WITH_DETAIL, self.title, ProfileCatalog.findDisplayName(active_profile))
    ProfileWindow.init(self)
end

function DecorationWindow:buildTabContent()
    if self.selected_tab_index == GALLERY_TAB_INDEX then
        return self.gallery_tab_class:new(self:buildTabOptions(self:buildGalleryOptions()))
    end
    return self.layout_tab_class:new(self:buildTabOptions{})
end

-- Taking off a profile's only ornament means off: these windows have no Off card, and the profile stays as it is.
function DecorationWindow:applyDraft()
    if not self.draft:hasOrnament() then
        self.draft:chooseProfile(nil)
    end
    ProfileWindow.applyDraft(self)
end

return DecorationWindow
