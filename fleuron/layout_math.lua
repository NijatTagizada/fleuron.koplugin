-- Splits a width into equal parts with gaps between them; the last part takes the pixels left over by rounding,
-- so the parts and gaps always fill the whole width.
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

return LayoutMath
