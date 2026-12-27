-- What stands beside the preview in both tabs of the Frame window, as a PreviewGridTab method: the chosen frame's name
-- and category.
local Blitbuffer = require("ffi/blitbuffer")
local Geom = require("ui/geometry")
local LeftContainer = require("ui/widget/container/leftcontainer")
local TextWidget = require("ui/widget/textwidget")
local VerticalGroup = require("ui/widget/verticalgroup")
local FrameCatalog = require("fleuron/core/frame_catalog")
local GalleryCategory = require("fleuron/core/gallery_category")
local ImageName = require("fleuron/core/image_name")
local UiMetrics = require("fleuron/screens/ui_metrics")

local FrameChoiceLabel = {}

-- Without a frame the texts are empty but keep their room.
function FrameChoiceLabel.buildChoiceList(tab, width)
    local frame_settings = tab.draft:getOrnamentSettings().frame
    local name, category_text = "", ""
    if frame_settings then
        name = ImageName.format(frame_settings.frame_id)
        category_text = GalleryCategory.findText(FrameCatalog.findFrame(frame_settings.frame_id).category_id)
    end
    local text_group = VerticalGroup:new{
        align = "left",
        TextWidget:new{
            text = name,
            face = UiMetrics.getFace(UiMetrics.CONTROL_FONT_SIZE),
            bold = true,
            max_width = width,
        },
        TextWidget:new{
            text = category_text,
            face = UiMetrics.getFace(UiMetrics.LABEL_FONT_SIZE),
            fgcolor = Blitbuffer.COLOR_GRAY_4,
            max_width = width,
        },
    }
    return LeftContainer:new{ dimen = Geom:new{ w = width, h = text_group:getSize().h }, text_group }
end

return FrameChoiceLabel
