-- A tappable ornament image (or a dash for "no ornament") above a label. The chosen tile has a bold label and thin
-- lines at its four corners. Used for preset cards and Gallery cells.
-- Holding the tile calls hold_callback, when given.
local Blitbuffer = require("ffi/blitbuffer")
local CenterContainer = require("ui/widget/container/centercontainer")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")
local Size = require("ui/size")
local TextWidget = require("ui/widget/textwidget")
local VerticalGroup = require("ui/widget/verticalgroup")
local UiMetrics = require("fleuron/screens/ui_metrics")
local OrnamentImage = require("fleuron/widgets/ornament_image")

local OrnamentTile = InputContainer:extend{
    width = nil,
    height = nil,
    image_path = nil,
    label = nil,
    is_selected = false,
    callback = nil,
    hold_callback = nil,
}

local NO_ORNAMENT_MARK = "—"

function OrnamentTile:init()
    self.dimen = Geom:new{ w = self.width, h = self.height }
    self.ges_events.TapSelect = { GestureRange:new{ ges = "tap", range = function() return self.dimen end } }
    if self.hold_callback then
        self.ges_events.HoldSelect = { GestureRange:new{ ges = "hold", range = function() return self.dimen end } }
    end
    local inset = UiMetrics.BORDER + Size.padding.default
    local inner_width = self.width - 2 * inset
    local label_face = UiMetrics.getFace(UiMetrics.LABEL_FONT_SIZE)
    local label_widget = TextWidget:new{
        text = self.label,
        face = label_face,
        bold = self.is_selected,
        max_width = inner_width,
    }
    local label_height = label_widget:getSize().h
    local image_height = self.height - 2 * inset - label_height
    local image_widget
    if self.image_path then
        image_widget = OrnamentImage:new{ image_path = self.image_path, width = inner_width, height = image_height }
    else
        image_widget = CenterContainer:new{
            dimen = Geom:new{ w = inner_width, h = image_height },
            TextWidget:new{ text = NO_ORNAMENT_MARK, face = label_face },
        }
    end
    self[1] = CenterContainer:new{
        dimen = Geom:new{ w = self.width, h = self.height },
        VerticalGroup:new{
            image_widget,
            CenterContainer:new{ dimen = Geom:new{ w = inner_width, h = label_height }, label_widget },
        },
    }
end

function OrnamentTile:paintTo(blitbuffer, left, top)
    InputContainer.paintTo(self, blitbuffer, left, top)
    if self.is_selected then
        self:paintCorners(blitbuffer, left, top)
    end
end

function OrnamentTile:paintCorners(blitbuffer, left, top)
    local length, thickness = UiMetrics.CORNER_LINE_LENGTH, UiMetrics.BORDER
    for _index, line_top in ipairs({ top, top + self.height - thickness }) do
        blitbuffer:paintRect(left, line_top, length, thickness, Blitbuffer.COLOR_BLACK)
        blitbuffer:paintRect(left + self.width - length, line_top, length, thickness, Blitbuffer.COLOR_BLACK)
    end
    for _index, line_left in ipairs({ left, left + self.width - thickness }) do
        blitbuffer:paintRect(line_left, top, thickness, length, Blitbuffer.COLOR_BLACK)
        blitbuffer:paintRect(line_left, top + self.height - length, thickness, length, Blitbuffer.COLOR_BLACK)
    end
end

function OrnamentTile:onTapSelect()
    self.callback()
    return true
end

function OrnamentTile:onHoldSelect()
    self.hold_callback()
    return true
end

return OrnamentTile
