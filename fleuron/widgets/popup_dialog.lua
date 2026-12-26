-- A small dialog in the look of Fleuron's windows, centered over the screen: a bold title, an optional message,
-- then rows of buttons.
-- A tap outside it or the Back key closes it; a button closes it before running its callback, if it has one.
-- button_rows: list of rows, each a list of { text, callback, is_enabled (default true) }.
local Blitbuffer = require("ffi/blitbuffer")
local CenterContainer = require("ui/widget/container/centercontainer")
local Device = require("device")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")
local TextBoxWidget = require("ui/widget/textboxwidget")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local UiMetrics = require("fleuron/screens/ui_metrics")
local ButtonRow = require("fleuron/widgets/button_row")
local SeparatorLine = require("fleuron/widgets/separator_line")

local PopupDialog = InputContainer:extend{
    title = nil,
    message = nil,
    button_rows = nil,
}

function PopupDialog:init()
    local screen_size = Device.screen:getSize()
    self.dimen = Geom:new{ x = 0, y = 0, w = screen_size.w, h = screen_size.h }
    if Device:hasKeys() then
        self.key_events.Close = { { Device.input.group.Back } }
    end
    self.ges_events.TapClose = { GestureRange:new{ ges = "tap", range = self.dimen } }
    local text_group = VerticalGroup:new{ self:buildText(self.title, UiMetrics.CONTROL_FONT_SIZE, true) }
    if self.message then
        table.insert(text_group, VerticalSpan:new{ width = UiMetrics.GAP })
        table.insert(text_group, self:buildText(self.message, UiMetrics.LABEL_FONT_SIZE, false))
    end
    local content = VerticalGroup:new{
        FrameContainer:new{
            bordersize = 0,
            padding = UiMetrics.CONTENT_PADDING,
            text_group,
        },
        SeparatorLine:new{ width = UiMetrics.POPUP_WIDTH },
    }
    for row_index, buttons in ipairs(self.button_rows) do
        if row_index > 1 then
            table.insert(content, SeparatorLine:new{
                width = UiMetrics.POPUP_WIDTH,
                background = Blitbuffer.COLOR_LIGHT_GRAY,
            })
        end
        table.insert(content, ButtonRow:new{
            width = UiMetrics.POPUP_WIDTH,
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

function PopupDialog:buildText(text, font_size, is_bold)
    return TextBoxWidget:new{
        text = text,
        face = UiMetrics.getFace(font_size),
        bold = is_bold,
        alignment = "center",
        width = UiMetrics.POPUP_WIDTH - 2 * UiMetrics.CONTENT_PADDING,
    }
end

-- The same buttons, each closing the dialog before its own callback.
function PopupDialog:closeBeforeCallbacks(buttons)
    local closing_buttons = {}
    for _index, button in ipairs(buttons) do
        table.insert(closing_buttons, {
            text = button.text,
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
