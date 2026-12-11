-- Sizes shared by the settings window and its widgets, scaled to the screen like KOReader's own Size.
-- Touch targets stay at least about 8 mm high on a 300 dpi screen.
local Screen = require("device").screen
local Size = require("ui/size")

local UiMetrics = {
    TAB_HEIGHT = Size.item.height_large,
    TAB_FONT_SIZE = 18,
    SELECTED_TAB_LINE_HEIGHT = Screen:scaleBySize(3),
    SEPARATOR_LINE_HEIGHT = Size.line.medium,
}

return UiMetrics
