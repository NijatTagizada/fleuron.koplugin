-- Base of the settings tabs: a page preview with a choice beside it, then, under a line,
-- paged items. The preview takes the height the items leave, never less than MINIMUM_PREVIEW_HEIGHT; items that do
-- not fit under it go on pages. Without the preview (is_preview_shown false) the choices stand side by side and the
-- items fill the height.
-- A tab sets column_count, or minimum_column_width to fit as many columns as the width allows, and defines
-- buildItems(). The choice is focus_role, the role the tab edits (in the Corners window a corner), unless the tab
-- defines its own buildChoices(); buildScopeChoices() offers whether Apply is for all books or this book. A tab may
-- also define its own buildChoiceList(width, is_stacked).
-- buildHeading() may return a widget to stand on the page buttons' line. Items are ornament cards unless the tab
-- defines buildPage(page_items, row_height); buildItems() may set row_height to fit them.
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local InputContainer = require("ui/widget/container/inputcontainer")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local LayoutMath = require("fleuron/core/layout_math")
local OrnamentCatalog = require("fleuron/core/ornament_catalog")
local OrnamentRole = require("fleuron/core/ornament_role")
local UiMetrics = require("fleuron/screens/ui_metrics")
local OrnamentGrid = require("fleuron/widgets/ornament_grid")
local OrnamentPreview = require("fleuron/widgets/ornament_preview")
local PagedGrid = require("fleuron/widgets/paged_grid")
local RadioList = require("fleuron/widgets/radio_list")
local SeparatorLine = require("fleuron/widgets/separator_line")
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
    is_opening_on_selected = false,
    on_role_change = nil,
    is_for_all_books = true,
    on_scope_change = nil,
    show_parent = nil,
}

local ROLE_TEXTS = {
    [OrnamentRole.HEADPIECE] = _("Headpiece"),
    [OrnamentRole.TAILPIECE] = _("Tailpiece"),
}

local MAXIMUM_PREVIEW_WIDTH_RATIO = 0.45

local function buildSection(content)
    return FrameContainer:new{ bordersize = 0, padding = UiMetrics.CONTENT_PADDING, content }
end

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
    local free_height = self.height - 4 * UiMetrics.CONTENT_PADDING - UiMetrics.SEPARATOR_LINE_HEIGHT
    local choice_row = not self.is_preview_shown and self:buildChoiceList(self.inner_width, false)
    local items = self:buildItems()
    local paged_grid = PagedGrid:new{
        width = self.inner_width,
        max_height = free_height - (choice_row and choice_row:getSize().h or UiMetrics.MINIMUM_PREVIEW_HEIGHT),
        column_count = self.column_count,
        row_height = self.row_height,
        is_filling_height = not self.is_preview_shown,
        heading = self:buildHeading(),
        items = items,
        buildPage = function(page_items, row_height) return self:buildPage(page_items, row_height) end,
        page_number = self.page_number,
        is_opening_on_selected = self.is_opening_on_selected,
        on_page_change = function(page_number) self:showPage(page_number) end,
        show_parent = self.show_parent,
    }
    self.page_number = paged_grid.page_number
    self.is_opening_on_selected = false
    self[1] = VerticalGroup:new{
        buildSection(choice_row or self:buildPreviewRow(free_height - paged_grid:getSize().h)),
        SeparatorLine:new{ width = self.width },
        buildSection(paged_grid),
    }
end

function PreviewGridTab:buildPreviewRow(height)
    local preview = OrnamentPreview:new{
        max_width = math.floor(self.inner_width * MAXIMUM_PREVIEW_WIDTH_RATIO),
        height = height,
        ornament_settings = self.draft:getOrnamentSettings(),
        focus_role = self.focus_role,
    }
    return HorizontalGroup:new{
        preview,
        HorizontalSpan:new{ width = UiMetrics.GAP },
        self:buildChoiceList(self.inner_width - preview:getSize().w - UiMetrics.GAP, true),
    }
end

function PreviewGridTab:buildChoiceList(width, is_stacked)
    return RadioList:new{ width = width, is_stacked = is_stacked, choices = self:buildChoices() }
end

function PreviewGridTab:buildHeading()
    return nil
end

-- The choices for a RadioList: here the roles, each with its ornament's name.
function PreviewGridTab:buildChoices()
    local choices = {}
    for _index, role in ipairs(OrnamentRole.ALL) do
        local ornament = self.draft:getOrnamentSettings()[role]
        table.insert(choices, {
            title = ROLE_TEXTS[role],
            detail = ornament and OrnamentCatalog.findDisplayName(ornament.ornament_id),
            is_selected = role == self.focus_role,
            callback = function() self:chooseRole(role) end,
        })
    end
    return choices
end

-- The other role opens on the page with its own selected item; an empty one stays on the page shown.
function PreviewGridTab:chooseRole(role)
    self.focus_role = role
    self.is_opening_on_selected = true
    self.on_role_change(role)
    self:redraw()
end

function PreviewGridTab:buildScopeChoices()
    return {
        {
            title = _("All books"),
            is_selected = self.is_for_all_books,
            callback = function() self:chooseScope(true) end,
        },
        {
            title = _("This book"),
            is_selected = not self.is_for_all_books,
            callback = function() self:chooseScope(false) end,
        },
    }
end

function PreviewGridTab:chooseScope(is_for_all_books)
    self.is_for_all_books = is_for_all_books
    self.on_scope_change(is_for_all_books)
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
