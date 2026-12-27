-- The button of Fleuron's windows: a touch target high, with the window's control font. Takes every Button option.
-- No vertical padding: KOReader's Button adds it around the given height, and layouts count on that height.
local Button = require("ui/widget/button")
local UiMetrics = require("fleuron/screens/ui_metrics")

return Button:extend{
    height = UiMetrics.TOUCH_TARGET_HEIGHT,
    padding_v = 0,
    text_font_face = UiMetrics.FONT_FACE,
    text_font_size = UiMetrics.CONTROL_FONT_SIZE,
}
