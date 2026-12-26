-- The profile's frame and corners on the book's page, as a view module of ReaderView, which paints them on every page
-- turn: they are built once per screen size, so a page turn only copies them.
local Screen = require("device").screen
local Widget = require("ui/widget/widget")
local CornerLimits = require("fleuron/core/corner_limits")
local FrameCatalog = require("fleuron/core/frame_catalog")
local FrameLimits = require("fleuron/core/frame_limits")
local CornerImages = require("fleuron/widgets/corner_images")
local FrameImage = require("fleuron/widgets/frame_image")

local PageDecoration = Widget:extend{}

function PageDecoration:init()
    self.images = {}
end

-- nil draws nothing.
function PageDecoration:setProfile(profile)
    self:free()
    self.frame_settings = FrameLimits.clampFrame(profile and profile.frame)
    self.corners_settings = CornerLimits.clampCorners(profile and profile.corners)
end

function PageDecoration:buildImages(width, height)
    self:free()
    self.width, self.height = width, height
    if self.frame_settings then
        table.insert(self.images, FrameImage:new{
            width = width,
            height = height,
            frame_settings = self.frame_settings,
            image_path = FrameCatalog.buildImagePath(self.frame_settings.frame_id),
        })
    end
    if self.corners_settings then
        table.insert(self.images, CornerImages:new{
            width = width,
            height = height,
            corners_settings = self.corners_settings,
        })
    end
end

function PageDecoration:paintTo(blitbuffer, left, top)
    local width, height = Screen:getWidth(), Screen:getHeight()
    if self.width ~= width or self.height ~= height then
        self:buildImages(width, height)
    end
    for _index, image in ipairs(self.images) do
        image:paintTo(blitbuffer, left, top)
    end
end

-- The next painting builds the images again.
function PageDecoration:free()
    for _index, image in ipairs(self.images) do
        image:free()
    end
    self.images = {}
    self.width, self.height = nil, nil
end

return PageDecoration
