-- A row of the Layout tab: a label on the left and a control at the right edge. The row grows with a higher control.
-- buildControl(max_width) returns the control, at most as wide as the room the label leaves.
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local LeftContainer = require("ui/widget/container/leftcontainer")
local TextWidget = require("ui/widget/textwidget")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local UiMetrics = require("fleuron/screens/ui_metrics")

local LabeledRow = WidgetContainer:extend{
    width = nil,
    label = nil,
    buildControl = nil,
}

function LabeledRow:init()
    local label_widget = TextWidget:new{
        text = self.label,
        face = UiMetrics.getFace(UiMetrics.CONTROL_FONT_SIZE),
    }
    local control = self.buildControl(self.width - label_widget:getSize().w - UiMetrics.GAP)
    self[1] = HorizontalGroup:new{
        LeftContainer:new{
            dimen = Geom:new{ w = self.width - control:getSize().w, h = UiMetrics.LAYOUT_ROW_HEIGHT },
            label_widget,
        },
        control,
    }
end

return LabeledRow
