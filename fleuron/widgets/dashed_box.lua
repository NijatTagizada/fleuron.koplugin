-- A dashed line around a box of width x height that marks a place on the page preview.
local Blitbuffer = require("ffi/blitbuffer")
local Geom = require("ui/geometry")
local Screen = require("device").screen
local Widget = require("ui/widget/widget")
local UiMetrics = require("fleuron/screens/ui_metrics")

local DashedBox = Widget:extend{
    width = nil,
    height = nil,
}

local DASH_LENGTH = Screen:scaleBySize(4)

function DashedBox:init()
    self.dimen = Geom:new{ w = self.width, h = self.height }
end

local function paintDashedLine(blitbuffer, left, top, length, is_horizontal)
    local thickness = UiMetrics.BORDER
    for offset = 0, length - 1, 2 * DASH_LENGTH do
        local dash_length = math.min(DASH_LENGTH, length - offset)
        if is_horizontal then
            blitbuffer:paintRect(left + offset, top, dash_length, thickness, Blitbuffer.COLOR_GRAY_4)
        else
            blitbuffer:paintRect(left, top + offset, thickness, dash_length, Blitbuffer.COLOR_GRAY_4)
        end
    end
end

function DashedBox:paintTo(blitbuffer, left, top)
    paintDashedLine(blitbuffer, left, top, self.width, true)
    paintDashedLine(blitbuffer, left, top + self.height - UiMetrics.BORDER, self.width, true)
    paintDashedLine(blitbuffer, left, top, self.height, false)
    paintDashedLine(blitbuffer, left + self.width - UiMetrics.BORDER, top, self.height, false)
end

return DashedBox
