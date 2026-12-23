-- A frame for a page of width x height, built once from the pieces of its image and kept until free().
-- Building never raises: a broken image draws nothing.
-- image_path: the frame's large image, or its small copy for a small page (faster to decode).
-- The PNGs are saved as gray with alpha, so they decode to the small gray-and-alpha buffer type.
local Blitbuffer = require("ffi/blitbuffer")
local RenderImage = require("ui/renderimage")
local Widget = require("ui/widget/widget")
local FrameCatalog = require("fleuron/core/frame_catalog")
local NineSliceLayout = require("fleuron/core/nine_slice_layout")
local PluginLogger = require("fleuron/core/plugin_logger")

local FrameImage = Widget:extend{
    width = nil,
    height = nil,
    frame_settings = nil,
    image_path = nil,
}

function FrameImage:init()
    self.drawings = {}
    local is_built, error_message = pcall(self.buildDrawings, self)
    if not is_built then
        PluginLogger.warn("could not build the page frame:", error_message)
        self:free()
    end
end

-- The part of the image a tile shows. Tiles are measured in the large image; image_scale is the size of this one.
local function cutTile(image, tile, image_scale)
    local left = math.floor(tile.image_x * image_scale + 0.5)
    local top = math.floor(tile.image_y * image_scale + 0.5)
    local right = math.floor((tile.image_x + tile.image_width) * image_scale + 0.5)
    local bottom = math.floor((tile.image_y + tile.image_height) * image_scale + 0.5)
    return image:viewport(left, top, math.max(1, right - left), math.max(1, bottom - top))
end

-- Every tile is scaled straight from the image, so nothing is resized twice and blurred.
local function drawTiles(buffer, image, tiles, image_scale)
    for _index, tile in ipairs(tiles) do
        local image_part = cutTile(image, tile, image_scale)
        local scaled_part = RenderImage:scaleBlitBuffer(image_part, tile.width, tile.height, false)
        buffer:blitFrom(scaled_part, tile.x, tile.y)
        scaled_part:free()
    end
end

function FrameImage:buildDrawings()
    local image = RenderImage:renderImageFile(self.image_path)
    if not image then
        return
    end
    local frame = FrameCatalog.findFrame(self.frame_settings.frame_id)
    local image_scale = image:getWidth() / frame.image_width
    for _index, piece in ipairs(NineSliceLayout.listPieces(frame, self.frame_settings, self.width, self.height)) do
        local buffer = Blitbuffer.new(piece.width, piece.height, image:getType())
        table.insert(self.drawings, { buffer = buffer, page_x = piece.page_x, page_y = piece.page_y })
        drawTiles(buffer, image, piece.tiles, image_scale)
    end
    image:free()
end

function FrameImage:paintTo(blitbuffer, left, top)
    for _index, drawing in ipairs(self.drawings) do
        blitbuffer:pmulalphablitFrom(drawing.buffer, left + drawing.page_x, top + drawing.page_y)
    end
end

function FrameImage:free()
    for _index, drawing in ipairs(self.drawings) do
        drawing.buffer:free()
    end
    self.drawings = {}
end

return FrameImage
