-- A tappable ornament image (or a dash for "no ornament") above a label. The chosen tile has a bold label and thin
-- rounded lines at its four corners. Used for preset cards and Gallery cells.
local Blitbuffer = require("ffi/blitbuffer")
local CenterContainer = require("ui/widget/container/centercontainer")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local Size = require("ui/size")
local TextWidget = require("ui/widget/textwidget")
local VerticalGroup = require("ui/widget/verticalgroup")
local UiMetrics = require("fleuron/screens/ui_metrics")
local OrnamentImage = require("fleuron/widgets/ornament_image")
local TappableWidget = require("fleuron/widgets/tappable_widget")

local OrnamentTile = TappableWidget:extend{
    width = nil,
    height = nil,
    image_path = nil,
    label = nil,
    is_selected = false,
}

local NO_ORNAMENT_MARK = "—"

function OrnamentTile:init()
    self:setTapArea(self.width, self.height)
    local inset = UiMetrics.BORDER + Size.padding.default
    local inner_width = self.width - 2 * inset
    local label_face = UiMetrics.getFace(UiMetrics.LABEL_FONT_SIZE)
    local label_widget = TextWidget:new{
        text = self.label,
        face = label_face,
        bold = self.is_selected,
        max_width = inner_width,
    }
    local label_height = label_widget:getSize().h
    local image_height = self.height - 2 * inset - label_height
    local image_widget
    if self.image_path then
        image_widget = OrnamentImage:new{ image_path = self.image_path, width = inner_width, height = image_height }
    else
        image_widget = CenterContainer:new{
            dimen = Geom:new{ w = inner_width, h = image_height },
            TextWidget:new{ text = NO_ORNAMENT_MARK, face = label_face },
        }
    end
    self[1] = FrameContainer:new{
        width = self.width,
        height = self.height,
        bordersize = UiMetrics.BORDER,
        color = self.is_selected and Blitbuffer.COLOR_BLACK or Blitbuffer.COLOR_WHITE,
        radius = UiMetrics.CORNER_RADIUS,
        padding = Size.padding.default,
        VerticalGroup:new{
            image_widget,
            CenterContainer:new{ dimen = Geom:new{ w = inner_width, h = label_height }, label_widget },
        },
    }
end

function OrnamentTile:paintTo(blitbuffer, left, top)
    TappableWidget.paintTo(self, blitbuffer, left, top)
    if self.is_selected then
        self:eraseSideMiddles(blitbuffer, left, top)
    end
end

-- Leaves only the corners of the frame.
function OrnamentTile:eraseSideMiddles(blitbuffer, left, top)
    local length, thickness = UiMetrics.CORNER_LINE_LENGTH, UiMetrics.BORDER
    for _index, line_top in ipairs({ top, top + self.height - thickness }) do
        blitbuffer:paintRect(left + length, line_top, self.width - 2 * length, thickness, Blitbuffer.COLOR_WHITE)
    end
    for _index, line_left in ipairs({ left, left + self.width - thickness }) do
        blitbuffer:paintRect(line_left, top + length, thickness, self.height - 2 * length, Blitbuffer.COLOR_WHITE)
    end
end

return OrnamentTile
