-- Places an ornament in a corner of the page. Its size and margin are percents of the page's short side: the size is
-- that of the image's longer side, the margin is the space to both edges of the page.
local LayoutMath = require("fleuron/core/layout_math")

local CornerLayout = {
    POSITIONS = {
        { id = "top_left", is_right = false, is_bottom = false },
        { id = "top_right", is_right = true, is_bottom = false },
        { id = "bottom_left", is_right = false, is_bottom = true },
        { id = "bottom_right", is_right = true, is_bottom = true },
    },
}

local function placeOnAxis(page_length, length, margin, is_at_end)
    return is_at_end and page_length - margin - length or margin
end

-- position: one of POSITIONS. Returns the image's page_x, page_y, width and height on the page.
function CornerLayout.placeImage(position, image_width, image_height, size_percent, margin_percent, page_width,
        page_height)
    local page_short_side = math.min(page_width, page_height)
    local longer_side = page_short_side * size_percent / 100
    local margin = math.floor(page_short_side * margin_percent / 100)
    local width, height = LayoutMath.fitShape(image_width, image_height, longer_side, longer_side)
    return {
        page_x = placeOnAxis(page_width, width, margin, position.is_right),
        page_y = placeOnAxis(page_height, height, margin, position.is_bottom),
        width = width,
        height = height,
    }
end

return CornerLayout
