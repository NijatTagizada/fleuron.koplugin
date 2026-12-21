-- Cuts a border image into nine slices and places eight of them on the page; the middle is not drawn.
-- The image is first scaled evenly so that its short side matches the page's short side. Corners then keep their
-- size; edges are stretched or shrunk along their length to fill the space between the corners.
-- insets: { left, top, right, bottom }, where the slice lines are; edge_depths: the same sides, how far from the
-- image's outer edge an edge slice holds ink. Only that band of an edge is drawn, the transparent rest is skipped.
-- Both are in pixels of the unscaled image.
local NineSliceLayout = {}

-- Start and size of the three slices of a span: first, the stretchable middle, last.
local function splitSpan(span_size, first_size, last_size)
    return {
        { start = 0, size = first_size },
        { start = first_size, size = span_size - first_size - last_size },
        { start = span_size - last_size, size = last_size },
    }
end

-- The inked bands of the first and last slices of a span, keyed like splitSpan's slices.
local function listInkBands(span_size, first_depth, last_depth)
    return {
        [1] = { start = 0, size = first_depth },
        [3] = { start = span_size - last_depth, size = last_depth },
    }
end

local function scaleLength(length, scale)
    return math.floor(length * scale + 0.5)
end

local function scaleSides(sides, scale)
    return {
        left = scaleLength(sides.left, scale),
        top = scaleLength(sides.top, scale),
        right = scaleLength(sides.right, scale),
        bottom = scaleLength(sides.bottom, scale),
    }
end

-- Returns the scaled image's width and height, and the pieces with a size: image_x, image_y, image_width,
-- image_height in the scaled image, page_x, page_y, page_width, page_height on the page.
function NineSliceLayout.listPieces(image_width, image_height, insets, edge_depths, page_width, page_height)
    local scale = math.min(page_width, page_height) / math.min(image_width, image_height)
    local scaled_width = scaleLength(image_width, scale)
    local scaled_height = scaleLength(image_height, scale)
    local slice_sizes = scaleSides(insets, scale)
    local ink_depths = scaleSides(edge_depths, scale)
    local image_columns = splitSpan(scaled_width, slice_sizes.left, slice_sizes.right)
    local image_rows = splitSpan(scaled_height, slice_sizes.top, slice_sizes.bottom)
    local page_columns = splitSpan(page_width, slice_sizes.left, slice_sizes.right)
    local page_rows = splitSpan(page_height, slice_sizes.top, slice_sizes.bottom)
    local image_ink_columns = listInkBands(scaled_width, ink_depths.left, ink_depths.right)
    local image_ink_rows = listInkBands(scaled_height, ink_depths.top, ink_depths.bottom)
    local page_ink_columns = listInkBands(page_width, ink_depths.left, ink_depths.right)
    local page_ink_rows = listInkBands(page_height, ink_depths.top, ink_depths.bottom)
    local pieces = {}
    for row_index = 1, 3 do
        for column_index = 1, 3 do
            local image_column, image_row = image_columns[column_index], image_rows[row_index]
            local page_column, page_row = page_columns[column_index], page_rows[row_index]
            if row_index == 2 then
                image_column, page_column = image_ink_columns[column_index], page_ink_columns[column_index]
            end
            if column_index == 2 then
                image_row, page_row = image_ink_rows[row_index], page_ink_rows[row_index]
            end
            if image_column and image_row and page_column.size > 0 and page_row.size > 0 then
                table.insert(pieces, {
                    image_x = image_column.start,
                    image_y = image_row.start,
                    image_width = image_column.size,
                    image_height = image_row.size,
                    page_x = page_column.start,
                    page_y = page_row.start,
                    page_width = page_column.size,
                    page_height = page_row.size,
                })
            end
        end
    end
    return scaled_width, scaled_height, pieces
end

return NineSliceLayout
