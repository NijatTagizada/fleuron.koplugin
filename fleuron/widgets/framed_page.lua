-- An empty page of width x height with a frame around it. has_border adds a thin rounded line around the page, inside
-- that size. Without frame_settings (see FrameLimits.clampFrame) the page has no frame.
local Blitbuffer = require("ffi/blitbuffer")
local Geom = require("ui/geometry")
local Widget = require("ui/widget/widget")
local FrameCatalog = require("fleuron/core/frame_catalog")
local UiMetrics = require("fleuron/screens/ui_metrics")
local FrameImage = require("fleuron/widgets/frame_image")

local FramedPage = Widget:extend{
    width = nil,
    height = nil,
    frame_settings = nil,
    has_border = false,
}

function FramedPage:init()
    self.dimen = Geom:new{ w = self.width, h = self.height }
    self.border = self.has_border and UiMetrics.BORDER or 0
    if self.frame_settings then
        self.frame_image = FrameImage:new{
            width = self.width - 2 * self.border,
            height = self.height - 2 * self.border,
            frame_settings = self.frame_settings,
            image_path = FrameCatalog.buildSmallImagePath(self.frame_settings.frame_id),
        }
    end
end

-- Drawn on its own white buffer first, as OrnamentImage: a screen KOReader inverts itself shows half-transparent
-- pixels wrong.
function FramedPage:paintTo(blitbuffer, left, top)
    local page_buffer = Blitbuffer.new(self.width, self.height, blitbuffer:getType())
    page_buffer:fill(Blitbuffer.COLOR_WHITE)
    if self.has_border then
        page_buffer:paintBorder(0, 0, self.width, self.height, self.border, Blitbuffer.COLOR_DARK_GRAY,
            UiMetrics.CORNER_RADIUS, true)
    end
    if self.frame_image then
        self.frame_image:paintTo(page_buffer, self.border, self.border)
    end
    blitbuffer:blitFrom(page_buffer, left, top, 0, 0, self.width, self.height)
    page_buffer:free()
end

function FramedPage:free()
    if self.frame_image then
        self.frame_image:free()
    end
end

return FramedPage
