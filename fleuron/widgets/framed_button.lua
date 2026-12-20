-- A button with a thin rounded frame. Its height includes the frame, which KOReader's Button adds around the height.
local UiMetrics = require("fleuron/screens/ui_metrics")
local ControlButton = require("fleuron/widgets/control_button")

local FramedButton = ControlButton:extend{
    radius = UiMetrics.BUTTON_RADIUS,
}

function FramedButton:init()
    self.height = self.height - 2 * self.bordersize
    ControlButton.init(self)
end

return FramedButton
