-- A row of borderless buttons sharing the width equally, in the look of Fleuron's windows (e.g. Cancel | Apply).
-- buttons: list of { text, callback, is_enabled (default true), is_preselected }.
local Blitbuffer = require("ffi/blitbuffer")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local LayoutMath = require("fleuron/core/layout_math")
local ControlButton = require("fleuron/widgets/control_button")

local ButtonRow = HorizontalGroup:extend{
    width = nil,
    buttons = nil,
    show_parent = nil,
}

function ButtonRow:init()
    local button_widths = LayoutMath.splitWidth(self.width, #self.buttons, 0)
    for button_index, button in ipairs(self.buttons) do
        table.insert(self, ControlButton:new{
            text = button.text,
            width = button_widths[button_index],
            bordersize = 0,
            -- With a background KOReader rounds the button's corners, so it does not cover a popup's rounded corners.
            background = Blitbuffer.COLOR_WHITE,
            enabled = button.is_enabled ~= false,
            preselect = button.is_preselected,
            show_parent = self.show_parent,
            callback = button.callback,
        })
    end
end

return ButtonRow
