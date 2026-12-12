-- The settings window's button: a touch target high, with the window's control font. Takes every Button option.
local Button = require("ui/widget/button")
local UiMetrics = require("fleuron/screens/ui_metrics")

return Button:extend{
    height = UiMetrics.TOUCH_TARGET_HEIGHT,
    text_font_face = UiMetrics.FONT_FACE,
    text_font_size = UiMetrics.CONTROL_FONT_SIZE,
}
