-- A labelled number with − and + buttons. A press moves the value one step, kept valid by clampValue(value);
-- a button whose step would not change the value is disabled. The stepper redraws itself, then on_change(value).
local HorizontalGroup = require("ui/widget/horizontalgroup")
local InputContainer = require("ui/widget/container/inputcontainer")
local UIManager = require("ui/uimanager")
local LayoutMath = require("fleuron/core/layout_math")
local UiMetrics = require("fleuron/screens/ui_metrics")
local ControlButton = require("fleuron/widgets/control_button")
local ControlValue = require("fleuron/widgets/control_value")
local LabeledRow = require("fleuron/widgets/labeled_row")

local ValueStepper = InputContainer:extend{
    width = nil,
    height = UiMetrics.TOUCH_TARGET_HEIGHT,
    label = nil,
    value = nil,
    step = nil,
    clampValue = nil,
    on_change = nil,
    show_parent = nil,
}

local DECREASE_TEXT = "−"
local INCREASE_TEXT = "+"
local DECREASE, INCREASE = -1, 1

function ValueStepper:init()
    self:buildStepper()
end

function ValueStepper:findNextValue(direction)
    return self.clampValue(self.value + direction * self.step)
end

function ValueStepper:buildStepButton(text, direction, button_width)
    return ControlButton:new{
        text = text,
        width = button_width,
        height = self.height,
        enabled = self:findNextValue(direction) ~= self.value,
        show_parent = self.show_parent,
        callback = function() self:changeValue(direction) end,
    }
end

function ValueStepper:buildControls(controls_width)
    local decrease_width, value_width, increase_width = unpack(LayoutMath.splitWidth(controls_width, 3, 0))
    return HorizontalGroup:new{
        self:buildStepButton(DECREASE_TEXT, DECREASE, decrease_width),
        ControlValue:new{ width = value_width, height = self.height, text = tostring(self.value) },
        self:buildStepButton(INCREASE_TEXT, INCREASE, increase_width),
    }
end

function ValueStepper:buildStepper()
    self[1] = LabeledRow:new{
        width = self.width,
        height = self.height,
        label = self.label,
        buildControl = function(controls_width) return self:buildControls(controls_width) end,
    }
end

function ValueStepper:changeValue(direction)
    local next_value = self:findNextValue(direction)
    if next_value == self.value then
        return
    end
    self.value = next_value
    self:buildStepper()
    UIManager:setDirty(self.show_parent, UiMetrics.REFRESH_MODE, self.dimen)
    self.on_change(next_value)
end

return ValueStepper
