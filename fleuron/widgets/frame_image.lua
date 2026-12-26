-- The frame of a page, built from the pieces of its image. An image that cannot be read draws nothing.
-- image_path: the frame's large image, or its small copy for a small page (faster to decode).
-- The PNGs are saved as gray with alpha, so they decode to the small gray-and-alpha buffer type.
local Blitbuffer = require("ffi/blitbuffer")
local RenderImage = require("ui/renderimage")
local FrameCatalog = require("fleuron/core/frame_catalog")
local NineSliceLayout = require("fleuron/core/nine_slice_layout")
local PageDrawings = require("fleuron/widgets/page_drawings")

local FrameImage = PageDrawings:extend{
    frame_settings = nil,
    image_path = nil,
}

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
        self:addDrawing(buffer, piece.page_x, piece.page_y)
        drawTiles(buffer, image, piece.tiles, image_scale)
    end
    image:free()
end

return FrameImage
