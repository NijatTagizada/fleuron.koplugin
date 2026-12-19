-- Draws an ornament in the four corners of the page, as a view module of ReaderView.
-- ReaderView paints it on every page turn, so the image is scaled once per screen size and kept until free().
local RenderImage = require("ui/renderimage")
local Screen = require("device").screen
local Widget = require("ui/widget/widget")
local CornerLayout = require("fleuron/core/corner_layout")
local OrnamentCatalog = require("fleuron/core/ornament_catalog")

local ORNAMENT_ID = "fs_08"
local IMAGE_HEIGHT_TO_WIDTH = 300 / 387
local IMAGE_WIDTH_TO_SHORT_SIDE = 0.5

local CornerOrnaments = Widget:extend{}

-- Leaves self.image nil when the image cannot be read; it is not tried again until the screen size changes.
function CornerOrnaments:prepareImage(screen_width, screen_height)
    self:free()
    self.screen_width = screen_width
    self.screen_height = screen_height
    local image_path = OrnamentCatalog.findImagePath(ORNAMENT_ID)
    if not image_path then
        return
    end
    local image_width = math.floor(math.min(screen_width, screen_height) * IMAGE_WIDTH_TO_SHORT_SIDE)
    local image_height = math.floor(image_width * IMAGE_HEIGHT_TO_WIDTH)
    self.image = RenderImage:renderImageFile(image_path, false, image_width, image_height)
    self.corner_parts = CornerLayout.listCornerParts(screen_width, screen_height, image_width, image_height)
end

function CornerOrnaments:paintTo(bb, x, y)
    local screen_width, screen_height = Screen:getWidth(), Screen:getHeight()
    if screen_width ~= self.screen_width or screen_height ~= self.screen_height then
        self:prepareImage(screen_width, screen_height)
    end
    if not self.image then
        return
    end
    for _index, part in ipairs(self.corner_parts) do
        bb:pmulalphablitFrom(self.image, x + part.screen_x, y + part.screen_y, part.image_x, part.image_y,
            part.width, part.height)
    end
end

function CornerOrnaments:free()
    if self.image then
        self.image:free()
        self.image = nil
    end
end

return CornerOrnaments
