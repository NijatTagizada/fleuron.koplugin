-- An ornament image scaled to fit a box without stretching, centered in it on a white ground.
-- With no image_path, or a box with no room, nothing is drawn.
-- In night mode an ornament or corner is inverted with the screen, as in the book, so no light box stays behind it. The
-- user's own headpieces and tailpieces keep their colors, and so a light box.
local Blitbuffer = require("ffi/blitbuffer")
local CenterContainer = require("ui/widget/container/centercontainer")
local Geom = require("ui/geometry")
local ImageWidget = require("ui/widget/imagewidget")
local OrnamentCatalog = require("fleuron/core/ornament_catalog")

local OrnamentImage = CenterContainer:extend{
    image_path = nil,
    width = nil,
    height = nil,
}

function OrnamentImage:init()
    self.dimen = Geom:new{ w = self.width, h = self.height }
    if self.image_path and self.width > 0 and self.height > 0 then
        self[1] = ImageWidget:new{
            file = self.image_path,
            width = self.width,
            height = self.height,
            scale_factor = 0,
            alpha = true,
            original_in_nightmode = OrnamentCatalog.isCustomImagePath(self.image_path),
        }
    end
end

-- Drawn on its own buffer first: on a screen that KOReader inverts itself (night mode without hardware support),
-- it turns every half-transparent pixel white, and the fine lines run together.
function OrnamentImage:paintTo(blitbuffer, left, top)
    if not self[1] then
        return
    end
    local box_buffer = Blitbuffer.new(self.width, self.height, blitbuffer:getType())
    box_buffer:fill(Blitbuffer.COLOR_WHITE)
    CenterContainer.paintTo(self, box_buffer, 0, 0)
    blitbuffer:blitFrom(box_buffer, left, top, 0, 0, self.width, self.height)
    box_buffer:free()
end

return OrnamentImage
