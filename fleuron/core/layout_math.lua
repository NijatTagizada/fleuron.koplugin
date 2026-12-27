-- Layout arithmetic for any screen size: splitting a width into equal parts, how many columns and rows of a card
-- grid fit and how tall the rows are when they fill the height. Split parts always fill the whole width: the last
-- part takes the pixels left over by rounding.
local LayoutMath = {}

-- Returns a list of part_count widths.
function LayoutMath.splitWidth(total_width, part_count, gap)
    local usable_width = total_width - gap * (part_count - 1)
    local regular_width = math.floor(usable_width / part_count)
    local widths = {}
    for part_index = 1, part_count - 1 do
        widths[part_index] = regular_width
    end
    widths[part_count] = usable_width - regular_width * (part_count - 1)
    return widths
end

-- Parts of part_length with gaps between them that fit in the length; at least 1, even without room.
function LayoutMath.countFittingParts(length, part_length, gap)
    return math.max(1, math.floor((length + gap) / (part_length + gap)))
end

-- Height of each of row_count rows that, with the gaps between them, fill the height; never below minimum_row_height.
function LayoutMath.stretchRowHeight(height, row_count, gap, minimum_row_height)
    return math.max(minimum_row_height, math.floor((height - gap * (row_count - 1)) / row_count))
end

-- grid: item_count, column_count, height, row_height, gap, navigator_height.
-- Returns how many items to show at once: all of them when they fit, otherwise the whole rows (at least one) that
-- fit next to a page navigator of navigator_height.
function LayoutMath.countItemsPerPage(grid)
    local function countFittingItems(height)
        return LayoutMath.countFittingParts(height, grid.row_height, grid.gap) * grid.column_count
    end
    if countFittingItems(grid.height) >= grid.item_count then
        return grid.item_count
    end
    return countFittingItems(grid.height - grid.navigator_height)
end

-- The largest size with the shape's proportions that fits in max_width x max_height. Returns width, height.
function LayoutMath.fitShape(shape_width, shape_height, max_width, max_height)
    local scale = math.min(max_width / shape_width, max_height / shape_height)
    return math.floor(shape_width * scale), math.floor(shape_height * scale)
end

return LayoutMath
