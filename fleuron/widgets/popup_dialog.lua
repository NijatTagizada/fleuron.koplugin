-- A small dialog in the settings window's look, centered over the screen: a bold title, then rows of buttons.
-- A tap outside it or the Back key closes it; a button closes it before running its callback, if it has one.
-- button_rows: list of rows, each a list of { text, callback, is_enabled (default true) }.
local Blitbuffer = require("ffi/blitbuffer")
local CenterContainer = require("ui/widget/container/centercontainer")
local Device = require("device")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local InputContainer = require("ui/widget/container/inputcontainer")
local TextBoxWidget = require("ui/widget/textboxwidget")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local LayoutMath = require("fleuron/core/layout_math")
local UiMetrics = require("fleuron/screens/ui_metrics")
local ControlButton = require("fleuron/widgets/control_button")
local SeparatorLine = require("fleuron/widgets/separator_line")

local PopupDialog = InputContainer:extend{
    title = nil,
    button_rows = nil,
}

function PopupDialog:init()
    local screen_size = Device.screen:getSize()
    self.dimen = Geom:new{ x = 0, y = 0, w = screen_size.w, h = screen_size.h }
    if Device:hasKeys() then
        self.key_events.Close = { { Device.input.group.Back } }
    end
    self.ges_events.TapClose = { GestureRange:new{ ges = "tap", range = self.dimen } }
    local content = VerticalGroup:new{
        FrameContainer:new{
            bordersize = 0,
            padding = UiMetrics.CONTENT_PADDING,
            TextBoxWidget:new{
                text = self.title,
                face = UiMetrics.getFace(UiMetrics.CONTROL_FONT_SIZE),
                bold = true,
                alignment = "center",
                width = UiMetrics.POPUP_WIDTH - 2 * UiMetrics.CONTENT_PADDING,
            },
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
        table.insert(content, self:buildButtonRow(buttons))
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

function PopupDialog:buildButtonRow(buttons)
    local button_widths = LayoutMath.splitWidth(UiMetrics.POPUP_WIDTH, #buttons, 0)
    local row = HorizontalGroup:new{}
    for button_index, button in ipairs(buttons) do
        table.insert(row, ControlButton:new{
            text = button.text,
            width = button_widths[button_index],
            bordersize = 0,
            enabled = button.is_enabled ~= false,
            show_parent = self,
            callback = function()
                self:onClose()
                if button.callback then
                    button.callback()
                end
            end,
        })
    end
    return row
end

function PopupDialog:onShow()
    UIManager:setDirty(self, UiMetrics.REFRESH_MODE, self.popup_frame.dimen)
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
