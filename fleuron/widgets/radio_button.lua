-- One tappable choice of a RadioList: KOReader's radio mark, a title, bold when chosen, and an optional gray detail.
-- The texts are measured, so nothing is cut or drawn over: a detail without room after the title goes under it, a
-- title wider than the button takes more lines, and the button grows with them from a touch target's height.
local Blitbuffer = require("ffi/blitbuffer")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local InputContainer = require("ui/widget/container/inputcontainer")
local LeftContainer = require("ui/widget/container/leftcontainer")
local RadioMark = require("ui/widget/radiomark")
local TextBoxWidget = require("ui/widget/textboxwidget")
local TextWidget = require("ui/widget/textwidget")
local VerticalGroup = require("ui/widget/verticalgroup")
local UiMetrics = require("fleuron/screens/ui_metrics")

local RadioButton = InputContainer:extend{
    width = nil,
    title = nil,
    detail = nil,
    is_selected = false,
    callback = nil,
}

function RadioButton:init()
    self.title_face = UiMetrics.getFace(UiMetrics.CONTROL_FONT_SIZE)
    local radio_mark = RadioMark:new{ checked = self.is_selected, face = self.title_face }
    local texts = self:buildTexts(self.width - 2 * UiMetrics.CONTENT_PADDING - radio_mark:getSize().w)
    local height = math.max(UiMetrics.TOUCH_TARGET_HEIGHT, texts:getSize().h)
    self.dimen = Geom:new{ w = self.width, h = height }
    self.ges_events.TapSelect = { GestureRange:new{ ges = "tap", range = function() return self.dimen end } }
    self[1] = LeftContainer:new{
        dimen = Geom:new{ w = self.width, h = height },
        HorizontalGroup:new{ HorizontalSpan:new{ width = UiMetrics.CONTENT_PADDING }, radio_mark, texts },
    }
end

function RadioButton:buildTexts(text_width)
    local title_widget = TextWidget:new{ text = self.title, face = self.title_face, bold = self.is_selected }
    local detail_widget = self.detail and TextWidget:new{
        text = self.detail,
        face = UiMetrics.getFace(UiMetrics.LABEL_FONT_SIZE),
        fgcolor = Blitbuffer.COLOR_GRAY_4,
        max_width = text_width,
    }
    local detail_room = detail_widget and UiMetrics.GAP + detail_widget:getSize().w or 0
    if title_widget:getSize().w + detail_room <= text_width then
        return HorizontalGroup:new{ title_widget, HorizontalSpan:new{ width = UiMetrics.GAP }, detail_widget }
    end
    return VerticalGroup:new{
        align = "left",
        TextBoxWidget:new{ text = self.title, face = self.title_face, bold = self.is_selected, width = text_width },
        detail_widget,
    }
end

function RadioButton:onTapSelect()
    self.callback()
    return true
end

return RadioButton
