-- Cuts one image that holds four corner pieces into quarters and tells where each quarter goes on the screen.
local CornerLayout = {}

-- Returns four parts: screen_x and screen_y on the screen, image_x and image_y in the image, width and height of both.
function CornerLayout.listCornerParts(screen_width, screen_height, image_width, image_height)
    local part_width = math.floor(image_width / 2)
    local part_height = math.floor(image_height / 2)
    local columns = {
        { screen_x = 0, image_x = 0 },
        { screen_x = screen_width - part_width, image_x = image_width - part_width },
    }
    local rows = {
        { screen_y = 0, image_y = 0 },
        { screen_y = screen_height - part_height, image_y = image_height - part_height },
    }
    local corner_parts = {}
    for _row_index, row in ipairs(rows) do
        for _column_index, column in ipairs(columns) do
            table.insert(corner_parts, {
                screen_x = column.screen_x,
                screen_y = row.screen_y,
                image_x = column.image_x,
                image_y = row.image_y,
                width = part_width,
                height = part_height,
            })
        end
    end
    return corner_parts
end

return CornerLayout
