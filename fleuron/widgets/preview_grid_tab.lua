-- Base of the settings tabs that show a header, a preview and a paged card grid (Presets, Gallery).
-- The preview takes the height the header and the cards leave, never less than MINIMUM_PREVIEW_HEIGHT; cards that
-- do not fit under it go on pages. A tab sets column_count and focus_role (nil previews the whole page) and defines
-- buildHeader(), built once so its controls keep their state, and buildCards().
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local InputContainer = require("ui/widget/container/inputcontainer")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local UiMetrics = require("fleuron/ui_metrics")
local OrnamentPreview = require("fleuron/widgets/ornament_preview")
local PagedGrid = require("fleuron/widgets/paged_grid")

local PreviewGridTab = InputContainer:extend{
    width = nil,
    height = nil,
    draft = nil,
    column_count = nil,
    focus_role = nil,
    show_parent = nil,
}

function PreviewGridTab:init()
    self.dimen = Geom:new{ w = self.width, h = self.height }
    self.inner_width = self.width - 2 * UiMetrics.CONTENT_PADDING
    self.header = self:buildHeader()
    self:buildTab()
end

function PreviewGridTab:buildTab()
    local free_height = self.height - 2 * UiMetrics.CONTENT_PADDING - 2 * UiMetrics.GAP - self.header:getSize().h
    local paged_grid = PagedGrid:new{
        width = self.inner_width,
        max_height = free_height - UiMetrics.MINIMUM_PREVIEW_HEIGHT,
        column_count = self.column_count,
        items = self:buildCards(),
        page_number = self.page_number,
        on_page_change = function(page_number) self:showPage(page_number) end,
        show_parent = self.show_parent,
    }
    self.page_number = paged_grid.page_number
    self[1] = FrameContainer:new{
        width = self.width,
        height = self.height,
        bordersize = 0,
        padding = UiMetrics.CONTENT_PADDING,
        VerticalGroup:new{
            self.header,
            VerticalSpan:new{ width = UiMetrics.GAP },
            OrnamentPreview:new{
                width = self.inner_width,
                height = free_height - paged_grid:getSize().h,
                ornament_settings = self.draft:getOrnamentSettings(),
                focus_role = self.focus_role,
            },
            VerticalSpan:new{ width = UiMetrics.GAP },
            paged_grid,
        },
    }
end

function PreviewGridTab:redraw()
    self:buildTab()
    UIManager:setDirty(self.show_parent, UiMetrics.REFRESH_MODE, self.dimen)
end

function PreviewGridTab:showPage(page_number)
    self.page_number = page_number
    self:redraw()
end

return PreviewGridTab
