-- Items in rows of row_height that fit in max_height: when not all items fit, whole rows (at least one) are shown
-- with page buttons under them. With is_filling_height, paged rows grow from row_height so the grid fills
-- max_height, and the page buttons stay at the bottom on a last page with fewer rows. buildPage(page_items,
-- row_height) returns the widget showing one page. Without a page_number it opens on the page with the item marked
-- is_selected; after init page_number holds the page shown. A swipe over the grid turns the page as in KOReader's
-- menus: west to the next page, east to the previous one.
local BD = require("ui/bidi")
local GestureRange = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local LayoutMath = require("fleuron/core/layout_math")
local Pagination = require("fleuron/core/pagination")
local UiMetrics = require("fleuron/screens/ui_metrics")
local PageNavigator = require("fleuron/widgets/page_navigator")

local PagedGrid = InputContainer:extend{
    width = nil,
    max_height = nil,
    column_count = nil,
    row_height = nil,
    is_filling_height = false,
    items = nil,
    buildPage = nil,
    page_number = nil,
    on_page_change = nil,
    show_parent = nil,
}

local NAVIGATOR_HEIGHT = UiMetrics.TOUCH_TARGET_HEIGHT + UiMetrics.GAP
local PAGE_STEP_BY_SWIPE_DIRECTION = { west = 1, east = -1 }

local function findSelectedIndex(items)
    for item_index, item in ipairs(items) do
        if item.is_selected then
            return item_index
        end
    end
    return 1
end

function PagedGrid:init()
    local items_per_page = LayoutMath.countItemsPerPage{
        item_count = #self.items,
        column_count = self.column_count,
        height = self.max_height,
        row_height = self.row_height,
        gap = UiMetrics.GAP,
        navigator_height = NAVIGATOR_HEIGHT,
    }
    local is_paged = items_per_page < #self.items
    local is_stretching = self.is_filling_height and is_paged
    local row_height = self.row_height
    if is_stretching then
        row_height = LayoutMath.stretchRowHeight(self.max_height - NAVIGATOR_HEIGHT, items_per_page / self.column_count,
            UiMetrics.GAP, self.row_height)
    end
    self.page_number = self.page_number or Pagination.findPageOfItem(findSelectedIndex(self.items), items_per_page)
    local page_items = Pagination.sliceItems(self.items, self.page_number, items_per_page)
    local grid_group = VerticalGroup:new{ self.buildPage(page_items, row_height) }
    if is_paged then
        local empty_row_count = is_stretching and math.floor((items_per_page - #page_items) / self.column_count) or 0
        local empty_rows_height = empty_row_count * (row_height + UiMetrics.GAP)
        table.insert(grid_group, VerticalSpan:new{ width = UiMetrics.GAP + empty_rows_height })
        self.page_count = Pagination.countPages(#self.items, items_per_page)
        self.ges_events.Swipe = { GestureRange:new{ ges = "swipe", range = function() return self.dimen end } }
        table.insert(grid_group, PageNavigator:new{
            width = self.width,
            page_number = self.page_number,
            page_count = self.page_count,
            on_page_change = self.on_page_change,
            show_parent = self.show_parent,
        })
    end
    self[1] = grid_group
end

-- Returns false for a swipe that is not west or east, so the window can still use it.
function PagedGrid:onSwipe(_arguments, gesture)
    local page_step = PAGE_STEP_BY_SWIPE_DIRECTION[BD.flipDirectionIfMirroredUILayout(gesture.direction)]
    if not page_step then
        return false
    end
    local target_page = Pagination.stepPage(self.page_number, self.page_count, page_step)
    if target_page ~= self.page_number then
        self.on_page_change(target_page)
    end
    return true
end

return PagedGrid
