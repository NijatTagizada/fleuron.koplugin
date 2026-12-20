-- Base of the tappable boxes of which one is chosen (OrnamentTile, ChoiceCard): the chosen one has a thick border and
-- a check mark; the content keeps its size either way. Holding the box calls hold_callback, when given.
-- A subclass defines buildContent(inner_width, inner_height), the widget inside the border.
local CenterContainer = require("ui/widget/container/centercontainer")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")
local Size = require("ui/size")
local TextWidget = require("ui/widget/textwidget")
local UiMetrics = require("fleuron/screens/ui_metrics")
local UiTexts = require("fleuron/screens/ui_texts")
local OrnamentImage = require("fleuron/widgets/ornament_image")

local ChoiceBox = InputContainer:extend{
    width = nil,
    height = nil,
    image_path = nil,
    is_selected = false,
    callback = nil,
    hold_callback = nil,
}

local NO_ORNAMENT_MARK = "—"

function ChoiceBox:init()
    self.dimen = Geom:new{ w = self.width, h = self.height }
    self.ges_events.TapSelect = { GestureRange:new{ ges = "tap", range = function() return self.dimen end } }
    if self.hold_callback then
        self.ges_events.HoldSelect = { GestureRange:new{ ges = "hold", range = function() return self.dimen end } }
    end
    local border_size = self.is_selected and UiMetrics.SELECTED_LINE_THICKNESS or UiMetrics.BORDER
    local padding = Size.padding.default + UiMetrics.SELECTED_LINE_THICKNESS - border_size
    local frame_inset = border_size + padding
    self[1] = FrameContainer:new{
        width = self.width,
        height = self.height,
        bordersize = border_size,
        radius = UiMetrics.CORNER_RADIUS,
        padding = padding,
        self:buildContent(self.width - 2 * frame_inset, self.height - 2 * frame_inset),
    }
end

function ChoiceBox:markChosen(text)
    return (self.is_selected and UiTexts.CHECK_MARK or "") .. text
end

-- The ornament image, or a dash for "no ornament".
function ChoiceBox:buildImage(width, height)
    if self.image_path then
        return OrnamentImage:new{ image_path = self.image_path, width = width, height = height }
    end
    return CenterContainer:new{
        dimen = Geom:new{ w = width, h = height },
        TextWidget:new{ text = NO_ORNAMENT_MARK, face = UiMetrics.getFace(UiMetrics.LABEL_FONT_SIZE) },
    }
end

function ChoiceBox:onTapSelect()
    self.callback()
    return true
end

function ChoiceBox:onHoldSelect()
    self.hold_callback()
    return true
end

return ChoiceBox
