-- One tappable choice of a RadioList: KOReader's radio mark, a title, bold when chosen, and an optional gray detail.
-- The texts are measured, so nothing is cut or drawn over: a detail without room after the title goes under it, a
-- title wider than the button takes more lines, and the button grows with them from minimum_height. Without a width
-- the button is as wide as its texts.
-- A tap on the chosen one does nothing, so a stray tap never changes the screen. With is_checkbox the mark is a
-- checkbox instead, and every tap counts.
local Blitbuffer = require("ffi/blitbuffer")
local CheckMark = require("ui/widget/checkmark")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local LeftContainer = require("ui/widget/container/leftcontainer")
local RadioMark = require("ui/widget/radiomark")
local TextBoxWidget = require("ui/widget/textboxwidget")
local TextWidget = require("ui/widget/textwidget")
local VerticalGroup = require("ui/widget/verticalgroup")
local UiMetrics = require("fleuron/screens/ui_metrics")
local TappableWidget = require("fleuron/widgets/tappable_widget")

local RadioButton = TappableWidget:extend{
    width = nil,
    minimum_height = UiMetrics.TOUCH_TARGET_HEIGHT,
    title = nil,
    detail = nil,
    is_selected = false,
    is_checkbox = false,
}

function RadioButton:init()
    self.title_face = UiMetrics.getFace(UiMetrics.CONTROL_FONT_SIZE)
    local mark_class = self.is_checkbox and CheckMark or RadioMark
    local mark = mark_class:new{ checked = self.is_selected, face = self.title_face }
    local texts_left = UiMetrics.CONTENT_PADDING + mark:getSize().w
    local texts = self:buildTexts(self.width and self.width - texts_left - UiMetrics.CONTENT_PADDING or math.huge)
    local width = self.width or texts_left + texts:getSize().w
    local height = math.max(self.minimum_height, texts:getSize().h)
    self:setTapArea(width, height)
    self[1] = LeftContainer:new{
        dimen = Geom:new{ w = width, h = height },
        HorizontalGroup:new{ HorizontalSpan:new{ width = UiMetrics.CONTENT_PADDING }, mark, texts },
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
    local title_line = HorizontalGroup:new{ title_widget }
    if detail_widget then
        table.insert(title_line, HorizontalSpan:new{ width = UiMetrics.GAP })
        table.insert(title_line, detail_widget)
    end
    if title_line:getSize().w <= text_width then
        return title_line
    end
    return VerticalGroup:new{
        align = "left",
        TextBoxWidget:new{ text = self.title, face = self.title_face, bold = self.is_selected, width = text_width },
        detail_widget,
    }
end

function RadioButton:onTapSelect()
    if self.is_checkbox or not self.is_selected then
        TappableWidget.onTapSelect(self)
    end
    return true
end

return RadioButton
