-- Items in rows of row_height that fit in max_height: when not all items fit, whole rows (at least one) are shown
-- with page buttons above them. A heading widget, when given, stands at the start of that line and is always shown.
-- The grid keeps its height on a last page with fewer rows, and with a heading also when all items fit, so that line
-- never moves. With is_filling_height rows grow from row_height so the grid fills max_height.
-- buildPage(page_items, row_height) returns the widget showing one page. Without a page_number, or with
-- is_opening_on_selected, it opens on the page with the item marked is_selected, if there is one; after init
-- page_number holds the page shown. A swipe over the grid turns the page as in KOReader's menus: west to the next page,
-- east to the previous one.
local BD = require("ui/bidi")
local GestureRange = require("ui/gesturerange")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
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
    heading = nil,
    items = nil,
    buildPage = nil,
    page_number = nil,
    is_opening_on_selected = false,
    on_page_change = nil,
    show_parent = nil,
}

local TOP_LINE_HEIGHT = UiMetrics.TOUCH_TARGET_HEIGHT + UiMetrics.GAP
local PAGE_STEP_BY_SWIPE_DIRECTION = { west = 1, east = -1 }

local function findSelectedIndex(items)
    for item_index, item in ipairs(items) do
        if item.is_selected then
            return item_index
        end
    end
    return nil
end

function PagedGrid:countItemsPerPage()
    if self.heading then
        return self.column_count
            * LayoutMath.countFittingParts(self.max_height - TOP_LINE_HEIGHT, self.row_height, UiMetrics.GAP)
    end
    return LayoutMath.countItemsPerPage{
        item_count = #self.items,
        column_count = self.column_count,
        height = self.max_height,
        row_height = self.row_height,
        gap = UiMetrics.GAP,
        navigator_height = TOP_LINE_HEIGHT,
    }
end

function PagedGrid:buildNavigator(width)
    return PageNavigator:new{
        width = width,
        page_number = self.page_number,
        page_count = self.page_count,
        on_page_change = self.on_page_change,
        show_parent = self.show_parent,
    }
end

-- The heading, then the page buttons in the rest of the width, left empty when there is only one page.
function PagedGrid:buildTopLine()
    if not self.heading then
        return self:buildNavigator(self.width)
    end
    local rest_width = self.width - self.heading:getSize().w - UiMetrics.GAP
    return HorizontalGroup:new{
        self.heading,
        HorizontalSpan:new{ width = UiMetrics.GAP },
        self.page_count > 1 and self:buildNavigator(rest_width) or HorizontalSpan:new{ width = rest_width },
    }
end

function PagedGrid:findOpeningPage(items_per_page)
    local selected_index = findSelectedIndex(self.items)
    if selected_index and (self.is_opening_on_selected or not self.page_number) then
        return Pagination.findPageOfItem(selected_index, items_per_page)
    end
    return math.min(self.page_number or 1, self.page_count)
end

function PagedGrid:init()
    local items_per_page = self:countItemsPerPage()
    local row_count = math.ceil(items_per_page / self.column_count)
    self.page_count = Pagination.countPages(#self.items, items_per_page)
    local is_paged = self.page_count > 1
    local has_top_line = self.heading or is_paged
    local row_height = self.row_height
    if self.is_filling_height then
        local rows_height = self.max_height - (has_top_line and TOP_LINE_HEIGHT or 0)
        row_height = LayoutMath.stretchRowHeight(rows_height, row_count, UiMetrics.GAP, row_height)
    end
    self.page_number = self:findOpeningPage(items_per_page)
    local page_items = Pagination.sliceItems(self.items, self.page_number, items_per_page)
    local empty_row_count = row_count - math.ceil(#page_items / self.column_count)
    local grid_group = VerticalGroup:new{}
    if has_top_line then
        table.insert(grid_group, self:buildTopLine())
        table.insert(grid_group, VerticalSpan:new{ width = UiMetrics.GAP })
    end
    table.insert(grid_group, self.buildPage(page_items, row_height))
    table.insert(grid_group, VerticalSpan:new{ width = empty_row_count * (row_height + UiMetrics.GAP) })
    if is_paged then
        self.ges_events.Swipe = { GestureRange:new{ ges = "swipe", range = function() return self.dimen end } }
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
