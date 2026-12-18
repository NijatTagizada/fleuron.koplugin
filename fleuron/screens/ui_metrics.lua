-- Sizes, font and refresh mode shared by the settings window and its widgets, scaled to the screen like
-- KOReader's own Size. Touch targets stay at least about 8 mm high on a 300 dpi screen, the Layout tab's rows
-- about 6 mm.
-- Redraws use the "ui" refresh: fast and without a full-screen flash. Closing a window that showed images
-- flashes once, as KOReader's own image windows do, so no ghost of the images stays on e-ink.
local Font = require("ui/font")
local Screen = require("device").screen
local Size = require("ui/size")

local UiMetrics = {
    FONT_FACE = "cfont",
    REFRESH_MODE = "ui",
    CLOSE_REFRESH_MODE = "flashpartial",
    TOUCH_TARGET_HEIGHT = Size.item.height_large,
    LAYOUT_ROW_HEIGHT = Size.item.height_big,
    CONTROL_FONT_SIZE = 18,
    LABEL_FONT_SIZE = 16,
    CONTENT_PADDING = Size.padding.large,
    GAP = Size.padding.large,
    MENU_ICON_GAP = Size.padding.default,
    SEPARATOR_LINE_HEIGHT = Size.line.medium,
    BORDER = Size.border.button,
    SELECTED_LINE_THICKNESS = Screen:scaleBySize(3),
    CORNER_RADIUS = Size.radius.button,
    TILE_HEIGHT = Screen:scaleBySize(100),
    MINIMUM_TILE_WIDTH = Screen:scaleBySize(130),
    MINIMUM_PRESET_CARD_WIDTH = Screen:scaleBySize(180),
    LARGE_TILE_HEIGHT = Screen:scaleBySize(130),
    MINIMUM_PREVIEW_HEIGHT = Screen:scaleBySize(200),
    -- From the shorter screen side, so a popup keeps its width when the screen turns.
    POPUP_WIDTH = math.floor(math.min(Screen:getWidth(), Screen:getHeight()) * 0.8),
    PREVIEW_FONT_SIZE = 9,
    FOCUSED_PREVIEW_FONT_SIZE = 16,
}

function UiMetrics.getFace(font_size)
    return Font:getFace(UiMetrics.FONT_FACE, font_size)
end

return UiMetrics
