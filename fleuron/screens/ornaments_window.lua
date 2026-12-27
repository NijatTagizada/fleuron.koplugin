-- The Ornaments window: the headpiece and tailpiece of the book's chapters. Its tabs edit one of them at a time.
local GalleryTab = require("fleuron/screens/gallery_tab")
local LayoutTab = require("fleuron/screens/layout_tab")
local OrnamentRole = require("fleuron/core/ornament_role")
local DecorationWindow = require("fleuron/widgets/decoration_window")

return DecorationWindow:extend{
    gallery_tab_class = GalleryTab,
    layout_tab_class = LayoutTab,
    selected_role = OrnamentRole.HEADPIECE,
}
