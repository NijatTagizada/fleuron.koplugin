-- The Corners window: an ornament for each corner of the book's page. Its tabs edit one corner at a time.
local CornerGalleryTab = require("fleuron/screens/corner_gallery_tab")
local CornerLayout = require("fleuron/core/corner_layout")
local CornerLayoutTab = require("fleuron/screens/corner_layout_tab")
local DecorationWindow = require("fleuron/widgets/decoration_window")

return DecorationWindow:extend{
    gallery_tab_class = CornerGalleryTab,
    layout_tab_class = CornerLayoutTab,
    selected_role = CornerLayout.POSITIONS[1].id,
}
