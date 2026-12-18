-- A tappable card: an ornament image (or a dash for "no ornament") above a label. The chosen card has a thick
-- border and a check mark; the image area keeps its size either way. Used for preset cards and Gallery cells.
-- Holding the card calls hold_callback, when given.
local CenterContainer = require("ui/widget/container/centercontainer")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")
local Size = require("ui/size")
local TextWidget = require("ui/widget/textwidget")
local VerticalGroup = require("ui/widget/verticalgroup")
local UiMetrics = require("fleuron/screens/ui_metrics")
local UiTexts = require("fleuron/screens/ui_texts")
local OrnamentImage = require("fleuron/widgets/ornament_image")

local OrnamentTile = InputContainer:extend{
    width = nil,
    height = nil,
    image_path = nil,
    label = nil,
    is_selected = false,
    callback = nil,
    hold_callback = nil,
}

local NO_ORNAMENT_MARK = "—"

function OrnamentTile:init()
    self.dimen = Geom:new{ w = self.width, h = self.height }
    self.ges_events.TapSelect = { GestureRange:new{ ges = "tap", range = function() return self.dimen end } }
    if self.hold_callback then
        self.ges_events.HoldSelect = { GestureRange:new{ ges = "hold", range = function() return self.dimen end } }
    end
    local border_size = self.is_selected and UiMetrics.SELECTED_LINE_THICKNESS or UiMetrics.BORDER
    local padding = Size.padding.default + UiMetrics.SELECTED_LINE_THICKNESS - border_size
    local inner_width = self.width - 2 * (border_size + padding)
    local inner_height = self.height - 2 * (border_size + padding)
    local label_face = UiMetrics.getFace(UiMetrics.LABEL_FONT_SIZE)
    local label_widget = TextWidget:new{
        text = (self.is_selected and UiTexts.CHECK_MARK or "") .. self.label,
        face = label_face,
        bold = self.is_selected,
        max_width = inner_width,
    }
    local label_height = label_widget:getSize().h
    local image_height = inner_height - label_height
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
        bordersize = border_size,
        radius = UiMetrics.CORNER_RADIUS,
        padding = padding,
        VerticalGroup:new{
            image_widget,
            CenterContainer:new{ dimen = Geom:new{ w = inner_width, h = label_height }, label_widget },
        },
    }
end

function OrnamentTile:onTapSelect()
    self.callback()
    return true
end

function OrnamentTile:onHoldSelect()
    self.hold_callback()
    return true
end

return OrnamentTile
