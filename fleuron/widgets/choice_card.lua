-- A choice box with a title, on two lines when it is long, and an optional detail line under it. With has_image an
-- ornament image stands before the texts.
local Blitbuffer = require("ffi/blitbuffer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local LeftContainer = require("ui/widget/container/leftcontainer")
local TextBoxWidget = require("ui/widget/textboxwidget")
local TextWidget = require("ui/widget/textwidget")
local VerticalGroup = require("ui/widget/verticalgroup")
local UiMetrics = require("fleuron/screens/ui_metrics")
local ChoiceBox = require("fleuron/widgets/choice_box")

local ChoiceCard = ChoiceBox:extend{
    title = nil,
    detail = nil,
    has_image = false,
}

local IMAGE_WIDTH_RATIO = 0.4

function ChoiceCard:buildTexts(text_width)
    local texts = VerticalGroup:new{
        align = "left",
        TextBoxWidget:new{
            text = self:markChosen(self.title),
            face = UiMetrics.getFace(UiMetrics.CONTROL_FONT_SIZE),
            bold = self.is_selected,
            width = text_width,
        },
    }
    if self.detail then
        table.insert(texts, TextWidget:new{
            text = self.detail,
            face = UiMetrics.getFace(UiMetrics.LABEL_FONT_SIZE),
            fgcolor = Blitbuffer.COLOR_GRAY_4,
            max_width = text_width,
        })
    end
    return texts
end

function ChoiceCard:buildContent(inner_width, inner_height)
    local content = HorizontalGroup:new{}
    local text_width = inner_width - UiMetrics.GAP
    if self.has_image then
        local image_width = math.floor(inner_width * IMAGE_WIDTH_RATIO)
        text_width = text_width - image_width
        table.insert(content, self:buildImage(image_width, inner_height))
    end
    table.insert(content, HorizontalSpan:new{ width = UiMetrics.GAP })
    table.insert(content, LeftContainer:new{
        dimen = Geom:new{ w = text_width, h = inner_height },
        self:buildTexts(text_width),
    })
    return content
end

return ChoiceCard
