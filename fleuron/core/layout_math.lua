-- Layout arithmetic for any screen size: splitting a width into equal parts, and how many rows of a card grid fit
-- in a height. Split parts always fill the whole width: the last part takes the pixels left over by rounding.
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

-- Rows of row_height with gaps between them that fit in the height; 0 when not even one fits.
function LayoutMath.countFittingRows(height, row_height, gap)
    return math.max(0, math.floor((height + gap) / (row_height + gap)))
end

-- grid: item_count, column_count, height, row_height, gap, navigator_height.
-- Returns how many items to show at once: all of them when they fit, otherwise the whole rows (at least one) that
-- fit next to a page navigator of navigator_height.
function LayoutMath.countItemsPerPage(grid)
    local function countFittingItems(height)
        return math.max(1, LayoutMath.countFittingRows(height, grid.row_height, grid.gap)) * grid.column_count
    end
    if countFittingItems(grid.height) >= grid.item_count then
        return grid.item_count
    end
    return countFittingItems(grid.height - grid.navigator_height)
end

return LayoutMath
