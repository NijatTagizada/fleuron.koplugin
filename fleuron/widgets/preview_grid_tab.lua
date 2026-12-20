-- Base of the settings tabs (Presets, Gallery, Layout): a page preview with two choice cards beside it, then paged
-- items. The preview takes the height the items leave, never less than MINIMUM_PREVIEW_HEIGHT; items that do not fit
-- under it go on pages. Without the preview (is_preview_shown false) the cards stand side by side and the items fill
-- the height.
-- A tab sets column_count, or minimum_column_width to fit as many columns as the width allows, and defines
-- buildItems(). The cards choose focus_role, the role the tab edits, unless the tab defines its own buildChoices().
-- buildHeading() may return a widget to stand on the page buttons' line. Items are ornament cards unless the tab sets
-- row_height and buildPage(page_items, row_height).
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local InputContainer = require("ui/widget/container/inputcontainer")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local LayoutMath = require("fleuron/core/layout_math")
local OrnamentCatalog = require("fleuron/core/ornament_catalog")
local OrnamentRole = require("fleuron/core/ornament_role")
local UiMetrics = require("fleuron/screens/ui_metrics")
local ChoiceCard = require("fleuron/widgets/choice_card")
local OrnamentGrid = require("fleuron/widgets/ornament_grid")
local OrnamentPreview = require("fleuron/widgets/ornament_preview")
local PagedGrid = require("fleuron/widgets/paged_grid")
local _ = require("fleuron_i18n").gettext

local PreviewGridTab = InputContainer:extend{
    width = nil,
    height = nil,
    draft = nil,
    column_count = nil,
    minimum_column_width = nil,
    row_height = UiMetrics.TILE_HEIGHT,
    focus_role = nil,
    is_preview_shown = true,
    on_role_change = nil,
    show_parent = nil,
}

local ROLE_TEXTS = {
    [OrnamentRole.HEADPIECE] = _("Headpiece"),
    [OrnamentRole.TAILPIECE] = _("Tailpiece"),
}

local MAXIMUM_PREVIEW_WIDTH_RATIO = 0.45

function PreviewGridTab:init()
    self.dimen = Geom:new{ w = self.width, h = self.height }
    self.inner_width = self.width - 2 * UiMetrics.CONTENT_PADDING
    if self.minimum_column_width then
        self.column_count = LayoutMath.countFittingParts(self.inner_width, self.minimum_column_width, UiMetrics.GAP)
    end
    self:buildTab()
end

function PreviewGridTab:buildPage(page_items, row_height)
    return OrnamentGrid:new{
        width = self.inner_width,
        column_count = self.column_count,
        tile_height = row_height,
        items = page_items,
    }
end

function PreviewGridTab:buildTab()
    local free_height = self.height - 2 * UiMetrics.CONTENT_PADDING - UiMetrics.GAP
    local minimum_top_height = self.is_preview_shown and UiMetrics.MINIMUM_PREVIEW_HEIGHT or UiMetrics.CHOICE_CARD_HEIGHT
    local paged_grid = PagedGrid:new{
        width = self.inner_width,
        max_height = free_height - minimum_top_height,
        column_count = self.column_count,
        row_height = self.row_height,
        is_filling_height = not self.is_preview_shown,
        heading = self:buildHeading(),
        items = self:buildItems(),
        buildPage = function(page_items, row_height) return self:buildPage(page_items, row_height) end,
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
            self.is_preview_shown and self:buildPreviewWithCards(free_height - paged_grid:getSize().h)
                or self:buildCards(false, self.inner_width, minimum_top_height),
            VerticalSpan:new{ width = UiMetrics.GAP },
            paged_grid,
        },
    }
end

function PreviewGridTab:buildPreviewWithCards(height)
    local preview = OrnamentPreview:new{
        max_width = math.floor(self.inner_width * MAXIMUM_PREVIEW_WIDTH_RATIO),
        height = height,
        ornament_settings = self.draft:getOrnamentSettings(),
    }
    return HorizontalGroup:new{
        preview,
        HorizontalSpan:new{ width = UiMetrics.GAP },
        self:buildCards(true, self.inner_width - preview:getSize().w - UiMetrics.GAP, height),
    }
end

-- The cards, stacked or side by side, filling the width and the height.
function PreviewGridTab:buildCards(is_stacked, width, height)
    local choices = self:buildChoices()
    local card_lengths = LayoutMath.splitWidth(is_stacked and height or width, #choices, UiMetrics.GAP)
    local card_group = is_stacked and VerticalGroup:new{} or HorizontalGroup:new{}
    local GapSpan = is_stacked and VerticalSpan or HorizontalSpan
    for choice_index, choice in ipairs(choices) do
        if choice_index > 1 then
            table.insert(card_group, GapSpan:new{ width = UiMetrics.GAP })
        end
        choice.width = is_stacked and width or card_lengths[choice_index]
        choice.height = is_stacked and card_lengths[choice_index] or height
        table.insert(card_group, ChoiceCard:new(choice))
    end
    return card_group
end

function PreviewGridTab:buildHeading()
    return nil
end

-- The ChoiceCard options of every card, without its size: here Headpiece and Tailpiece with their ornaments.
function PreviewGridTab:buildChoices()
    local choices = {}
    for _index, role in ipairs(OrnamentRole.ALL) do
        local ornament = self.draft:getOrnamentSettings()[role]
        table.insert(choices, {
            title = ROLE_TEXTS[role],
            detail = ornament and OrnamentCatalog.findDisplayName(ornament.ornament_id),
            has_image = true,
            image_path = ornament and OrnamentCatalog.findImagePath(ornament.ornament_id),
            is_selected = role == self.focus_role,
            callback = function() self:chooseRole(role) end,
        })
    end
    return choices
end

-- The other role opens on the page with its own selected item.
function PreviewGridTab:chooseRole(role)
    self.focus_role = role
    self.page_number = nil
    self.on_role_change(role)
    self:redraw()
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
