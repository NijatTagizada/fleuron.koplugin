-- A number between − and + buttons. A press calls on_change with the value one step further, kept valid by
-- clampValue(value), and the owner redraws; a button whose step would not change the value is disabled.
local HorizontalGroup = require("ui/widget/horizontalgroup")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local UiMetrics = require("fleuron/screens/ui_metrics")
local ControlValue = require("fleuron/widgets/control_value")
local FramedButton = require("fleuron/widgets/framed_button")

local ValueStepper = WidgetContainer:extend{
    value = nil,
    step = nil,
    clampValue = nil,
    on_change = nil,
    show_parent = nil,
}

-- The buttons stand at the same place for every value, so the width comes from the longest one.
local LONGEST_VALUE_TEXT = "0.25"

function ValueStepper:buildStepButton(text, value_change)
    local next_value = self.clampValue(self.value + value_change)
    return FramedButton:new{
        text = text,
        width = UiMetrics.LAYOUT_ROW_HEIGHT,
        height = UiMetrics.LAYOUT_ROW_HEIGHT,
        enabled = next_value ~= self.value,
        show_parent = self.show_parent,
        callback = function() self.on_change(next_value) end,
    }
end

function ValueStepper:init()
    self[1] = HorizontalGroup:new{
        self:buildStepButton("−", -self.step),
        ControlValue:new{
            width = ControlValue.measureTextWidth(LONGEST_VALUE_TEXT) + 3 * UiMetrics.GAP,
            height = UiMetrics.LAYOUT_ROW_HEIGHT,
            text = tostring(self.value),
        },
        self:buildStepButton("+", self.step),
    }
end

return ValueStepper
