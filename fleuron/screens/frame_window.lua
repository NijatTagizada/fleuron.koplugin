-- The Frame window: the Gallery · Layout tabs for the frame around the book's page, kept in the same profile as the
-- ornaments.
local FrameGalleryTab = require("fleuron/screens/frame_gallery_tab")
local FrameLayoutTab = require("fleuron/screens/frame_layout_tab")
local UiTexts = require("fleuron/screens/ui_texts")
local ProfileWindow = require("fleuron/widgets/profile_window")

local GALLERY_TAB_INDEX = 1

local FrameWindow = ProfileWindow:extend{
    tab_titles = { UiTexts.GALLERY, UiTexts.LAYOUT },
}

function FrameWindow:buildTabContent()
    if self.selected_tab_index == GALLERY_TAB_INDEX then
        return FrameGalleryTab:new(self:buildTabOptions(self:buildGalleryOptions()))
    end
    return FrameLayoutTab:new(self:buildTabOptions{})
end

-- Taking off a profile's only ornament means off: this window has no Off card, and the profile stays as it is.
function FrameWindow:applyDraft()
    if not self.draft:hasOrnament() then
        self.draft:chooseProfile(nil)
    end
    ProfileWindow.applyDraft(self)
end

return FrameWindow
