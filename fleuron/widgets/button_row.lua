-- A row of borderless buttons sharing the width equally, in the look of Fleuron's windows (e.g. Cancel | Apply). With
-- is_in_popup their text is not bold, so it differs from the popup's title, and a thin line stands between them.
-- buttons: list of { text, icon_name (see IconTextButton), callback, is_enabled (default true), is_preselected }.
local Blitbuffer = require("ffi/blitbuffer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local LineWidget = require("ui/widget/linewidget")
local LayoutMath = require("fleuron/core/layout_math")
local UiMetrics = require("fleuron/screens/ui_metrics")
local ControlButton = require("fleuron/widgets/control_button")
local IconTextButton = require("fleuron/widgets/icon_text_button")

local ButtonRow = HorizontalGroup:extend{
    width = nil,
    buttons = nil,
    is_in_popup = false,
    show_parent = nil,
}

function ButtonRow:init()
    local line_width = self.is_in_popup and UiMetrics.SEPARATOR_LINE_HEIGHT or 0
    local button_widths = LayoutMath.splitWidth(self.width, #self.buttons, line_width)
    for button_index, button in ipairs(self.buttons) do
        if self.is_in_popup and button_index > 1 then
            table.insert(self, LineWidget:new{
                dimen = Geom:new{ w = line_width, h = UiMetrics.TOUCH_TARGET_HEIGHT },
                background = Blitbuffer.COLOR_LIGHT_GRAY,
            })
        end
        table.insert(self, self:buildButton(button, button_widths[button_index]))
    end
end

function ButtonRow:buildButton(button, button_width)
    local button_options = {
        text = button.text,
        width = button_width,
        bordersize = 0,
        text_font_bold = not self.is_in_popup,
        enabled = button.is_enabled ~= false,
        preselect = button.is_preselected,
        show_parent = self.show_parent,
        callback = button.callback,
    }
    if button.icon_name then
        button_options.icon_name = button.icon_name
        return IconTextButton:new(button_options)
    end
    -- With a background KOReader rounds the button's corners, so it does not cover a popup's rounded corners.
    button_options.background = Blitbuffer.COLOR_WHITE
    return ControlButton:new(button_options)
end

return ButtonRow
