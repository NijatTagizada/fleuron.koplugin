-- The frame around the book's page, as a view module of ReaderView, which paints it on every page turn: the frame is
-- built once per screen size, so a page turn only copies its pieces.
local Screen = require("device").screen
local Widget = require("ui/widget/widget")
local FrameCatalog = require("fleuron/core/frame_catalog")
local FrameImage = require("fleuron/widgets/frame_image")

-- frame_settings: from FrameLimits.clampFrame; nil draws nothing.
local PageFrame = Widget:extend{
    frame_settings = nil,
}

function PageFrame:setFrameSettings(frame_settings)
    self:free()
    self.frame_settings = frame_settings
end

function PageFrame:buildFrameImage(width, height)
    self:free()
    self.frame_image = FrameImage:new{
        width = width,
        height = height,
        frame_settings = self.frame_settings,
        image_path = FrameCatalog.buildImagePath(self.frame_settings.frame_id),
    }
end

function PageFrame:paintTo(blitbuffer, left, top)
    if not self.frame_settings then
        return
    end
    local width, height = Screen:getWidth(), Screen:getHeight()
    if not self.frame_image or self.frame_image.width ~= width or self.frame_image.height ~= height then
        self:buildFrameImage(width, height)
    end
    self.frame_image:paintTo(blitbuffer, left, top)
end

function PageFrame:free()
    if self.frame_image then
        self.frame_image:free()
        self.frame_image = nil
    end
end

return PageFrame
