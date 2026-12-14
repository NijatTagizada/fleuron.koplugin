-- A settings row: a label on the left half, a control on the right half; as tall as a touch target unless
-- given a height.
-- buildControl(control_width) returns the control widget.
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local LeftContainer = require("ui/widget/container/leftcontainer")
local TextWidget = require("ui/widget/textwidget")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local LayoutMath = require("fleuron/core/layout_math")
local UiMetrics = require("fleuron/screens/ui_metrics")

local LabeledRow = WidgetContainer:extend{
    width = nil,
    height = UiMetrics.TOUCH_TARGET_HEIGHT,
    label = nil,
    buildControl = nil,
}

function LabeledRow:init()
    local label_width, control_width = unpack(LayoutMath.splitWidth(self.width, 2, UiMetrics.GAP))
    self[1] = HorizontalGroup:new{
        LeftContainer:new{
            dimen = Geom:new{ w = label_width + UiMetrics.GAP, h = self.height },
            TextWidget:new{
                text = self.label,
                face = UiMetrics.getFace(UiMetrics.CONTROL_FONT_SIZE),
                max_width = label_width,
            },
        },
        self.buildControl(control_width),
    }
end

return LabeledRow
