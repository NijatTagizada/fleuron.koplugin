-- The Frame window: the frame around the book's page.
local FrameGalleryTab = require("fleuron/screens/frame_gallery_tab")
local FrameLayoutTab = require("fleuron/screens/frame_layout_tab")
local DecorationWindow = require("fleuron/widgets/decoration_window")

return DecorationWindow:extend{
    gallery_tab_class = FrameGalleryTab,
    layout_tab_class = FrameLayoutTab,
}
