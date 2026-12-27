-- A small dialog in the look of Fleuron's windows, centered over the screen: a large bold title with a close button,
-- an optional message, then rows of buttons.
-- The close button, a tap outside the dialog or the Back key closes it; a button closes it before running its callback,
-- if it has one. A title that does not fit in TITLE_LINE_COUNT lines ends with "…".
-- button_rows: list of rows, each a list of { text, icon_name, callback, is_enabled (default true) } (see ButtonRow).
local Blitbuffer = require("ffi/blitbuffer")
local CenterContainer = require("ui/widget/container/centercontainer")
local Device = require("device")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local InputContainer = require("ui/widget/container/inputcontainer")
local TextBoxWidget = require("ui/widget/textboxwidget")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local UiMetrics = require("fleuron/screens/ui_metrics")
local ButtonRow = require("fleuron/widgets/button_row")
local ControlButton = require("fleuron/widgets/control_button")
local SeparatorLine = require("fleuron/widgets/separator_line")

local PopupDialog = InputContainer:extend{
    title = nil,
    message = nil,
    button_rows = nil,
}

local TITLE_LINE_COUNT = 2
local TITLE_LINE_HEIGHT_IN_EM = 0.2

function PopupDialog:init()
    local screen_size = Device.screen:getSize()
    self.dimen = Geom:new{ x = 0, y = 0, w = screen_size.w, h = screen_size.h }
    if Device:hasKeys() then
        self.key_events.Close = { { Device.input.group.Back } }
    end
    self.ges_events.TapClose = { GestureRange:new{ ges = "tap", range = self.dimen } }
    local content = VerticalGroup:new{ self:buildTitleRow(), SeparatorLine:new{ width = UiMetrics.POPUP_WIDTH } }
    if self.message then
        table.insert(content, self:buildMessage())
    end
    for row_index, buttons in ipairs(self.button_rows) do
        if row_index > 1 or self.message then
            table.insert(content, SeparatorLine:new{
                width = UiMetrics.POPUP_WIDTH,
                background = Blitbuffer.COLOR_LIGHT_GRAY,
            })
        end
        table.insert(content, ButtonRow:new{
            width = UiMetrics.POPUP_WIDTH,
            is_in_popup = true,
            buttons = self:closeBeforeCallbacks(buttons),
            show_parent = self,
        })
    end
    self.popup_frame = FrameContainer:new{
        background = Blitbuffer.COLOR_WHITE,
        bordersize = UiMetrics.BORDER,
        radius = UiMetrics.CORNER_RADIUS,
        padding = 0,
        content,
    }
    self[1] = CenterContainer:new{ dimen = self.dimen, self.popup_frame }
end

-- The room left of the title is as wide as the close button, so the title stands in the middle.
function PopupDialog:buildTitleRow()
    local side_width = UiMetrics.TOUCH_TARGET_HEIGHT
    local face = UiMetrics.getFace(UiMetrics.POPUP_TITLE_FONT_SIZE)
    return HorizontalGroup:new{
        HorizontalSpan:new{ width = side_width },
        FrameContainer:new{
            bordersize = 0,
            padding = 0,
            padding_top = UiMetrics.CONTENT_PADDING,
            padding_bottom = UiMetrics.CONTENT_PADDING,
            TextBoxWidget:new{
                text = self.title,
                face = face,
                bold = true,
                alignment = "center",
                width = UiMetrics.POPUP_WIDTH - 2 * side_width,
                line_height = TITLE_LINE_HEIGHT_IN_EM,
                -- TextBoxWidget rounds a line's height, so half a line more; height_adjust takes off what is not used.
                height = math.floor((TITLE_LINE_COUNT + 0.5) * (1 + TITLE_LINE_HEIGHT_IN_EM) * face.size),
                height_adjust = true,
                height_overflow_show_ellipsis = true,
            },
        },
        ControlButton:new{
            icon = "close",
            icon_width = UiMetrics.POPUP_ICON_SIZE,
            icon_height = UiMetrics.POPUP_ICON_SIZE,
            width = side_width,
            bordersize = 0,
            radius = UiMetrics.BUTTON_RADIUS,
            show_parent = self,
            callback = function() self:onClose() end,
        },
    }
end

function PopupDialog:buildMessage()
    return FrameContainer:new{
        bordersize = 0,
        padding = UiMetrics.CONTENT_PADDING,
        TextBoxWidget:new{
            text = self.message,
            face = UiMetrics.getFace(UiMetrics.LABEL_FONT_SIZE),
            alignment = "center",
            width = UiMetrics.POPUP_WIDTH - 2 * UiMetrics.CONTENT_PADDING,
        },
    }
end

-- The same buttons, each closing the dialog before its own callback.
function PopupDialog:closeBeforeCallbacks(buttons)
    local closing_buttons = {}
    for _index, button in ipairs(buttons) do
        table.insert(closing_buttons, {
            text = button.text,
            icon_name = button.icon_name,
            is_enabled = button.is_enabled,
            callback = function()
                self:onClose()
                if button.callback then
                    button.callback()
                end
            end,
        })
    end
    return closing_buttons
end

function PopupDialog:onShow()
    -- A function, because the frame knows its place only once it is painted.
    UIManager:setDirty(self, function() return UiMetrics.REFRESH_MODE, self.popup_frame.dimen end)
end

-- Returns false so the other windows also adapt to the new size.
function PopupDialog:onScreenResize()
    self:init()
    UIManager:setDirty(self, UiMetrics.REFRESH_MODE)
    return false
end

function PopupDialog:onTapClose(_arguments, gesture)
    if gesture.pos:notIntersectWith(self.popup_frame.dimen) then
        self:onClose()
    end
    return true
end

function PopupDialog:onClose()
    UIManager:close(self, UiMetrics.CLOSE_REFRESH_MODE, self.popup_frame.dimen)
    return true
end

return PopupDialog
