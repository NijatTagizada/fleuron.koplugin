-- The thin gray line between the parts of the settings window or of a popup.
local Blitbuffer = require("ffi/blitbuffer")
local Geom = require("ui/geometry")
local LineWidget = require("ui/widget/linewidget")
local UiMetrics = require("fleuron/screens/ui_metrics")

local SeparatorLine = LineWidget:extend{
    width = nil,
    background = Blitbuffer.COLOR_DARK_GRAY,
}

function SeparatorLine:init()
    self.dimen = Geom:new{ w = self.width, h = UiMetrics.SEPARATOR_LINE_HEIGHT }
end

return SeparatorLine
