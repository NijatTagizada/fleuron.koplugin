-- The Frame window's Gallery tab: pick the page frame, with a preview of the page. A tap on the chosen frame takes it
-- off. A tap changes only the draft and this tab.
local FrameCards = require("fleuron/screens/frame_cards")
local FrameCategories = require("fleuron/core/frame_categories")
local FrameChoiceLabel = require("fleuron/screens/frame_choice_label")
local UiMetrics = require("fleuron/screens/ui_metrics")
local CategoryGridTab = require("fleuron/widgets/category_grid_tab")

local FrameGalleryTab = CategoryGridTab:extend{
    categories = FrameCategories,
    row_height = UiMetrics.LARGE_TILE_HEIGHT,
    buildChoiceList = FrameChoiceLabel.buildChoiceList,
}

function FrameGalleryTab:buildItems()
    local frame_settings = self.draft:getOrnamentSettings().frame
    return FrameCards.buildCards(FrameCategories.listFrameIds(self.category_id),
        frame_settings and frame_settings.frame_id,
        function(frame_id) self:toggleFrame(frame_id) end)
end

function FrameGalleryTab:toggleFrame(frame_id)
    self.draft:toggleFrame(frame_id)
    self:redraw()
end

return FrameGalleryTab
