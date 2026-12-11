-- Sizes, font and refresh mode shared by the settings window and its widgets, scaled to the screen like
-- KOReader's own Size. Touch targets stay at least about 8 mm high on a 300 dpi screen.
-- Redraws use the "ui" refresh: fast and without a full-screen flash.
local Font = require("ui/font")
local Screen = require("device").screen
local Size = require("ui/size")

local UiMetrics = {
    FONT_FACE = "cfont",
    REFRESH_MODE = "ui",
    TOUCH_TARGET_HEIGHT = Size.item.height_large,
    CONTROL_FONT_SIZE = 18,
    LABEL_FONT_SIZE = 16,
    CONTENT_PADDING = Size.padding.large,
    GAP = Size.padding.large,
    SELECTED_TAB_LINE_HEIGHT = Screen:scaleBySize(3),
    SEPARATOR_LINE_HEIGHT = Size.line.medium,
    TILE_BORDER = Size.border.button,
    SELECTED_TILE_BORDER = Screen:scaleBySize(3),
    TILE_RADIUS = Size.radius.button,
    PREVIEW_BORDER = Size.border.button,
    PREVIEW_FONT_SIZE = 9,
    FOCUSED_PREVIEW_FONT_SIZE = 16,
}

function UiMetrics.getFace(font_size)
    return Font:getFace(UiMetrics.FONT_FACE, font_size)
end

return UiMetrics
