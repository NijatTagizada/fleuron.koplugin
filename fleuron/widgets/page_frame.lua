-- Draws a frame around the page from the pieces of one image, as a view module of ReaderView.
-- ReaderView paints it on every page turn, so the pieces are built once per screen size and kept until free();
-- a page turn only copies them. Building or drawing never raises: a broken image draws nothing.
-- The PNG is saved as gray with alpha, so it decodes to the small gray-and-alpha buffer type the page is copied from.
local Blitbuffer = require("ffi/blitbuffer")
local RenderImage = require("ui/renderimage")
local Screen = require("device").screen
local Widget = require("ui/widget/widget")
local FrameCatalog = require("fleuron/core/frame_catalog")
local NineSliceLayout = require("fleuron/core/nine_slice_layout")
local PluginLogger = require("fleuron/core/plugin_logger")

-- frame_settings: from FrameLimits.clampFrame; nil draws nothing.
local PageFrame = Widget:extend{
    frame_settings = nil,
}

-- Every tile is scaled straight from the full-size image, so nothing is resized twice and blurred.
local function drawTiles(buffer, image, tiles)
    for _index, tile in ipairs(tiles) do
        local image_part = image:viewport(tile.image_x, tile.image_y, tile.image_width, tile.image_height)
        local scaled_part = RenderImage:scaleBlitBuffer(image_part, tile.width, tile.height, false)
        buffer:blitFrom(scaled_part, tile.x, tile.y)
        scaled_part:free()
    end
end

-- The pieces are built again on the next painting.
function PageFrame:setFrameSettings(frame_settings)
    self.frame_settings = frame_settings
    self.screen_width = nil
end

function PageFrame:buildDrawings(screen_width, screen_height)
    if not self.frame_settings then
        return
    end
    local frame_id = self.frame_settings.frame_id
    local image = RenderImage:renderImageFile(FrameCatalog.buildImagePath(frame_id))
    if not image then
        return
    end
    self.drawings = {}
    local frame = FrameCatalog.findFrame(frame_id)
    for _index, piece in ipairs(NineSliceLayout.listPieces(frame, self.frame_settings, screen_width, screen_height)) do
        local buffer = Blitbuffer.new(piece.width, piece.height, image:getType())
        table.insert(self.drawings, { buffer = buffer, page_x = piece.page_x, page_y = piece.page_y })
        drawTiles(buffer, image, piece.tiles)
    end
    image:free()
end

function PageFrame:prepare(screen_width, screen_height)
    self:free()
    self.screen_width = screen_width
    self.screen_height = screen_height
    local is_built, error_message = pcall(self.buildDrawings, self, screen_width, screen_height)
    if not is_built then
        PluginLogger.warn("could not build the page frame:", error_message)
        self:free()
    end
end

function PageFrame:paintTo(bb, x, y)
    local screen_width, screen_height = Screen:getWidth(), Screen:getHeight()
    if screen_width ~= self.screen_width or screen_height ~= self.screen_height then
        self:prepare(screen_width, screen_height)
    end
    for _index, drawing in ipairs(self.drawings or {}) do
        bb:pmulalphablitFrom(drawing.buffer, x + drawing.page_x, y + drawing.page_y)
    end
end

function PageFrame:free()
    for _index, drawing in ipairs(self.drawings or {}) do
        drawing.buffer:free()
    end
    self.drawings = nil
end

return PageFrame
