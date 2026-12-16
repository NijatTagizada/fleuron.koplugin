-- An ornament image scaled to fit a box without stretching, centered in it, with its transparency kept.
-- With no image_path, or a box with no room, the box stays empty.
local CenterContainer = require("ui/widget/container/centercontainer")
local Geom = require("ui/geometry")
local ImageWidget = require("ui/widget/imagewidget")
local VerticalSpan = require("ui/widget/verticalspan")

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
        }
    else
        self[1] = VerticalSpan:new{ width = 0 }
    end
end

return OrnamentImage
