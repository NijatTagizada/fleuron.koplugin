-- Ornament cards in rows of column_count, all the same height, with gaps between them.
-- items: list of { image_path, frame_settings or corners_settings, label, is_selected, callback, hold_callback } (see
-- OrnamentTile).
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local LayoutMath = require("fleuron/core/layout_math")
local UiMetrics = require("fleuron/screens/ui_metrics")
local OrnamentTile = require("fleuron/widgets/ornament_tile")

local OrnamentGrid = WidgetContainer:extend{
    width = nil,
    column_count = nil,
    tile_height = nil,
    items = nil,
}

function OrnamentGrid:init()
    local column_widths = LayoutMath.splitWidth(self.width, self.column_count, UiMetrics.GAP)
    local grid = VerticalGroup:new{}
    local row
    for item_index, item in ipairs(self.items) do
        local column_index = (item_index - 1) % self.column_count + 1
        if column_index == 1 then
            if row then
                table.insert(grid, VerticalSpan:new{ width = UiMetrics.GAP })
            end
            row = HorizontalGroup:new{}
            table.insert(grid, row)
        else
            table.insert(row, HorizontalSpan:new{ width = UiMetrics.GAP })
        end
        table.insert(row, OrnamentTile:new{
            width = column_widths[column_index],
            height = self.tile_height,
            image_path = item.image_path,
            frame_settings = item.frame_settings,
            corners_settings = item.corners_settings,
            label = item.label,
            is_selected = item.is_selected,
            callback = item.callback,
            hold_callback = item.hold_callback,
        })
    end
    self[1] = grid
end

return OrnamentGrid
