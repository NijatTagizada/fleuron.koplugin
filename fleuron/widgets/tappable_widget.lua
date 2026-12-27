-- Base of the widgets that react to a tap anywhere on them, and to holding when hold_callback is given.
-- A subclass calls setTapArea(width, height) in its init.
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")

local TappableWidget = InputContainer:extend{
    callback = nil,
    hold_callback = nil,
}

function TappableWidget:setTapArea(width, height)
    self.dimen = Geom:new{ w = width, h = height }
    -- A function, because the widget knows its place only once it is painted.
    local function findArea() return self.dimen end
    self.ges_events.TapSelect = { GestureRange:new{ ges = "tap", range = findArea } }
    if self.hold_callback then
        self.ges_events.HoldSelect = { GestureRange:new{ ges = "hold", range = findArea } }
    end
end

function TappableWidget:onTapSelect()
    self.callback()
    return true
end

function TappableWidget:onHoldSelect()
    self.hold_callback()
    return true
end

return TappableWidget
