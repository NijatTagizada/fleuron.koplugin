-- A page of width x height with a frame around it or ornaments in its corners, drawn over the page's content as in the
-- book. content is a widget of the page's size; without it the page is empty. has_border adds a thin rounded line
-- around the page, inside that size. frame_settings is from FrameLimits.clampFrame, corners_settings from
-- CornerLimits.clampCorners; either may be missing.
local Blitbuffer = require("ffi/blitbuffer")
local Geom = require("ui/geometry")
local Widget = require("ui/widget/widget")
local FrameCatalog = require("fleuron/core/frame_catalog")
local UiMetrics = require("fleuron/screens/ui_metrics")
local CornerImages = require("fleuron/widgets/corner_images")
local FrameImage = require("fleuron/widgets/frame_image")

local FramedPage = Widget:extend{
    width = nil,
    height = nil,
    frame_settings = nil,
    corners_settings = nil,
    content = nil,
    has_border = false,
}

function FramedPage:init()
    self.dimen = Geom:new{ w = self.width, h = self.height }
    self.border = self.has_border and UiMetrics.BORDER or 0
    self.images = {}
    local inner_width, inner_height = self.width - 2 * self.border, self.height - 2 * self.border
    if self.frame_settings then
        table.insert(self.images, FrameImage:new{
            width = inner_width,
            height = inner_height,
            frame_settings = self.frame_settings,
            image_path = FrameCatalog.buildSmallImagePath(self.frame_settings.frame_id),
        })
    end
    if self.corners_settings then
        table.insert(self.images, CornerImages:new{
            width = inner_width,
            height = inner_height,
            corners_settings = self.corners_settings,
        })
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
    if self.content then
        self.content:paintTo(page_buffer, 0, 0)
    end
    for _index, image in ipairs(self.images) do
        image:paintTo(page_buffer, self.border, self.border)
    end
    blitbuffer:blitFrom(page_buffer, left, top, 0, 0, self.width, self.height)
    page_buffer:free()
end

function FramedPage:free()
    for _index, image in ipairs(self.images) do
        image:free()
    end
    if self.content then
        self.content:free()
    end
end

return FramedPage
