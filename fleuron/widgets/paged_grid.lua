-- Cards in a grid that fits in max_height: when not all cards fit, whole rows (at least one) are shown with page
-- buttons under them. Without a page_number it opens on the page with the selected card; after init page_number
-- holds the page shown. items: see OrnamentGrid.
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local LayoutMath = require("fleuron/layout_math")
local Pagination = require("fleuron/pagination")
local UiMetrics = require("fleuron/ui_metrics")
local OrnamentGrid = require("fleuron/widgets/ornament_grid")
local PageNavigator = require("fleuron/widgets/page_navigator")

local PagedGrid = WidgetContainer:extend{
    width = nil,
    max_height = nil,
    column_count = nil,
    items = nil,
    page_number = nil,
    on_page_change = nil,
    show_parent = nil,
}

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
        row_height = UiMetrics.TILE_HEIGHT,
        gap = UiMetrics.GAP,
        navigator_height = UiMetrics.TOUCH_TARGET_HEIGHT + UiMetrics.GAP,
    }
    self.page_number = self.page_number or Pagination.findPageOfItem(findSelectedIndex(self.items), items_per_page)
    local grid_group = VerticalGroup:new{
        OrnamentGrid:new{
            width = self.width,
            column_count = self.column_count,
            tile_height = UiMetrics.TILE_HEIGHT,
            items = Pagination.sliceItems(self.items, self.page_number, items_per_page),
        },
    }
    if items_per_page < #self.items then
        table.insert(grid_group, VerticalSpan:new{ width = UiMetrics.GAP })
        table.insert(grid_group, PageNavigator:new{
            width = self.width,
            page_number = self.page_number,
            page_count = Pagination.countPages(#self.items, items_per_page),
            on_page_change = self.on_page_change,
            show_parent = self.show_parent,
        })
    end
    self[1] = grid_group
end

return PagedGrid
