-- A bold value centered in a box as high as a touch target, shown between buttons (a stepper value, a page counter).
local CenterContainer = require("ui/widget/container/centercontainer")
local Geom = require("ui/geometry")
local TextWidget = require("ui/widget/textwidget")
local UiMetrics = require("fleuron/screens/ui_metrics")

local ControlValue = CenterContainer:extend{
    width = nil,
    height = UiMetrics.TOUCH_TARGET_HEIGHT,
    text = nil,
}

local function buildValueText(text, max_width)
    return TextWidget:new{
        text = text,
        face = UiMetrics.getFace(UiMetrics.CONTROL_FONT_SIZE),
        bold = true,
        max_width = max_width,
    }
end

function ControlValue.measureTextWidth(text)
    local value_text = buildValueText(text)
    local text_width = value_text:getSize().w
    value_text:free()
    return text_width
end

function ControlValue:init()
    self.dimen = Geom:new{ w = self.width, h = self.height }
    self[1] = buildValueText(self.text, self.width)
end

return ControlValue
