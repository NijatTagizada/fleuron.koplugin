-- Splits a list into pages of page_size items, for card grids that do not fit on the screen.
-- Page numbers start at 1; there is always at least one page, even for an empty list.
local Pagination = {}

function Pagination.countPages(item_count, page_size)
    return math.max(1, math.ceil(item_count / page_size))
end

-- The page page_step pages away, kept within 1 and page_count.
function Pagination.stepPage(page_number, page_count, page_step)
    return math.max(1, math.min(page_count, page_number + page_step))
end

-- The page that shows the item at item_index.
function Pagination.findPageOfItem(item_index, page_size)
    return math.floor((item_index - 1) / page_size) + 1
end

function Pagination.sliceItems(items, page_number, page_size)
    local page_items = {}
    local first_index = (page_number - 1) * page_size + 1
    for item_index = first_index, math.min(#items, first_index + page_size - 1) do
        table.insert(page_items, items[item_index])
    end
    return page_items
end

return Pagination
