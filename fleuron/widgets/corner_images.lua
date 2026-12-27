-- The ornaments in the corners of a page, each scaled and flipped once. A corner without settings, or with an image
-- that is missing or cannot be read, stays empty.
-- corners_settings: for each id of CornerLayout.POSITIONS corner_id, size_percent, horizontal_margin_percent,
-- vertical_margin_percent, is_flipped_horizontally and is_flipped_vertically.
local Blitbuffer = require("ffi/blitbuffer")
local RenderImage = require("ui/renderimage")
local CornerCatalog = require("fleuron/core/corner_catalog")
local CornerLayout = require("fleuron/core/corner_layout")
local PageDrawings = require("fleuron/widgets/page_drawings")

local CornerImages = PageDrawings:extend{
    corners_settings = nil,
}

-- KOReader cannot mirror an image, so its columns or rows are copied in reverse order.
local function flipImage(image, is_horizontal)
    local width, height = image:getWidth(), image:getHeight()
    local flipped_image = Blitbuffer.new(width, height, image:getType())
    if is_horizontal then
        for column = 0, width - 1 do
            flipped_image:blitFrom(image, width - 1 - column, 0, column, 0, 1, height)
        end
    else
        for row = 0, height - 1 do
            flipped_image:blitFrom(image, 0, height - 1 - row, 0, row, width, 1)
        end
    end
    image:free()
    return flipped_image
end

function CornerImages:buildCorner(position, corner_settings)
    local image_path = CornerCatalog.findImagePath(corner_settings.corner_id)
    local image = image_path and RenderImage:renderImageFile(image_path)
    if not image then
        return
    end
    local place = CornerLayout.placeImage(position, image:getWidth(), image:getHeight(), corner_settings,
        self.width, self.height)
    image = RenderImage:scaleBlitBuffer(image, place.width, place.height)
    if corner_settings.is_flipped_horizontally then
        image = flipImage(image, true)
    end
    if corner_settings.is_flipped_vertically then
        image = flipImage(image, false)
    end
    self:addDrawing(image, place.page_x, place.page_y)
end

function CornerImages:buildDrawings()
    for _index, position in ipairs(CornerLayout.POSITIONS) do
        local corner_settings = self.corners_settings[position.id]
        if corner_settings then
            self:buildCorner(position, corner_settings)
        end
    end
end

return CornerImages
