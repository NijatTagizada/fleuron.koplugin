-- Places an ornament in a corner of the page. Its size and margins are percents of the page's short side: the size is
-- that of the image's longer side, the margins are the spaces to the corner's two edges of the page.
local LayoutMath = require("fleuron/core/layout_math")

local CornerLayout = {
    POSITIONS = {
        { id = "top_left", is_right = false, is_bottom = false },
        { id = "top_right", is_right = true, is_bottom = false },
        { id = "bottom_left", is_right = false, is_bottom = true },
        { id = "bottom_right", is_right = true, is_bottom = true },
    },
}

-- nil when the id is not a corner's.
function CornerLayout.findPosition(position_id)
    for _index, position in ipairs(CornerLayout.POSITIONS) do
        if position.id == position_id then
            return position
        end
    end
    return nil
end

local function placeOnAxis(page_length, length, margin, is_at_end)
    return is_at_end and page_length - margin - length or margin
end

-- position: one of POSITIONS. corner_settings: size_percent, horizontal_margin_percent and vertical_margin_percent.
-- Returns the image's page_x, page_y, width and height on the page.
function CornerLayout.placeImage(position, image_width, image_height, corner_settings, page_width, page_height)
    local page_short_side = math.min(page_width, page_height)
    local longer_side = page_short_side * corner_settings.size_percent / 100
    local horizontal_margin = math.floor(page_short_side * corner_settings.horizontal_margin_percent / 100)
    local vertical_margin = math.floor(page_short_side * corner_settings.vertical_margin_percent / 100)
    local width, height = LayoutMath.fitShape(image_width, image_height, longer_side, longer_side)
    return {
        page_x = placeOnAxis(page_width, width, horizontal_margin, position.is_right),
        page_y = placeOnAxis(page_height, height, vertical_margin, position.is_bottom),
        width = width,
        height = height,
    }
end

return CornerLayout
