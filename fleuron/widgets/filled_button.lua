-- The settings window's main button: white text on black, with rounded corners.
-- The colors are set on the built parts: KOReader's Button has no text color option, and its own black look
-- (preselect) has square corners and, on a button with its own radius, is lost after a tap.
local Blitbuffer = require("ffi/blitbuffer")
local UiMetrics = require("fleuron/screens/ui_metrics")
local ControlButton = require("fleuron/widgets/control_button")

local FilledButton = ControlButton:extend{
    radius = UiMetrics.BUTTON_RADIUS,
    -- A long text is cut: shrinking it may give a text box, which is already drawn in black.
    avoid_text_truncation = false,
}

function FilledButton:init()
    ControlButton.init(self)
    self.frame.background = Blitbuffer.COLOR_BLACK
    self.label_widget.fgcolor = Blitbuffer.COLOR_WHITE
end

return FilledButton
