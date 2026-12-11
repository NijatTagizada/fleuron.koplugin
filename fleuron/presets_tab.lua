-- The Presets tab: whether the choice is for all books or this book, a preview of the whole page, and a card for
-- Off and every profile. A card tap changes only the draft and this tab; the book changes on Apply.
-- The preview takes the height the other parts leave, never less than MINIMUM_PREVIEW_HEIGHT: cards that do not
-- fit under it are split into pages, starting on the page with the chosen card.
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local InputContainer = require("ui/widget/container/inputcontainer")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local LayoutMath = require("fleuron/layout_math")
local Pagination = require("fleuron/pagination")
local PresetCards = require("fleuron/preset_cards")
local UiMetrics = require("fleuron/ui_metrics")
local ChoiceRow = require("fleuron/widgets/choice_row")
local LabeledRow = require("fleuron/widgets/labeled_row")
local OrnamentGrid = require("fleuron/widgets/ornament_grid")
local OrnamentPreview = require("fleuron/widgets/ornament_preview")
local PageNavigator = require("fleuron/widgets/page_navigator")
local _ = require("fleuron_i18n").gettext

local PresetsTab = InputContainer:extend{
    width = nil,
    height = nil,
    draft = nil,
    ordered_profiles = nil,
    is_for_all_books = true,
    on_scope_change = nil,
    show_parent = nil,
}

local COLUMN_COUNT = 3
local ALL_BOOKS_INDEX, THIS_BOOK_INDEX = 1, 2
local SCOPE_TEXTS = {
    [ALL_BOOKS_INDEX] = _("All books"),
    [THIS_BOOK_INDEX] = _("This book"),
}

function PresetsTab:init()
    self.dimen = Geom:new{ w = self.width, h = self.height }
    self.inner_width = self.width - 2 * UiMetrics.CONTENT_PADDING
    self.scope_row = LabeledRow:new{
        width = self.inner_width,
        label = _("Applies to"),
        buildControl = function(control_width)
            return ChoiceRow:new{
                width = control_width,
                choice_texts = SCOPE_TEXTS,
                selected_index = self.is_for_all_books and ALL_BOOKS_INDEX or THIS_BOOK_INDEX,
                style = ChoiceRow.STYLE.SEGMENTED,
                on_choose = function(choice_index) self.on_scope_change(choice_index == ALL_BOOKS_INDEX) end,
                show_parent = self.show_parent,
            }
        end,
    }
    self:buildTab()
end

local function findSelectedIndex(cards)
    for card_index, card in ipairs(cards) do
        if card.is_selected then
            return card_index
        end
    end
    return 1
end

-- Returns the cards on the current page and the page navigator, or nil when all cards fit.
function PresetsTab:pageCards(cards, cards_height)
    local cards_per_page = LayoutMath.countItemsPerPage{
        item_count = #cards,
        column_count = COLUMN_COUNT,
        height = cards_height,
        row_height = UiMetrics.TILE_HEIGHT,
        gap = UiMetrics.GAP,
        navigator_height = UiMetrics.TOUCH_TARGET_HEIGHT + UiMetrics.GAP,
    }
    if cards_per_page >= #cards then
        return cards, nil
    end
    self.page_number = self.page_number or Pagination.findPageOfItem(findSelectedIndex(cards), cards_per_page)
    local page_navigator = PageNavigator:new{
        width = self.inner_width,
        page_number = self.page_number,
        page_count = Pagination.countPages(#cards, cards_per_page),
        on_page_change = function(new_page_number) self:showPage(new_page_number) end,
        show_parent = self.show_parent,
    }
    return Pagination.sliceItems(cards, self.page_number, cards_per_page), page_navigator
end

function PresetsTab:buildTab()
    local cards = PresetCards.buildCards(self.ordered_profiles, self.draft:getSourceProfileId(),
        function(profile) self:chooseProfile(profile) end)
    local free_height = self.height - 2 * UiMetrics.CONTENT_PADDING - 2 * UiMetrics.GAP - self.scope_row:getSize().h
    local page_items, page_navigator = self:pageCards(cards, free_height - UiMetrics.MINIMUM_PREVIEW_HEIGHT)
    local card_grid = OrnamentGrid:new{
        width = self.inner_width,
        column_count = COLUMN_COUNT,
        tile_height = UiMetrics.TILE_HEIGHT,
        items = page_items,
    }
    local cards_group = VerticalGroup:new{ card_grid }
    if page_navigator then
        table.insert(cards_group, VerticalSpan:new{ width = UiMetrics.GAP })
        table.insert(cards_group, page_navigator)
    end
    local tab_group = VerticalGroup:new{
        self.scope_row,
        VerticalSpan:new{ width = UiMetrics.GAP },
        OrnamentPreview:new{
            width = self.inner_width,
            height = free_height - cards_group:getSize().h,
            ornament_settings = self.draft:getOrnamentSettings(),
        },
        VerticalSpan:new{ width = UiMetrics.GAP },
        cards_group,
    }
    self[1] = FrameContainer:new{
        width = self.width,
        height = self.height,
        bordersize = 0,
        padding = UiMetrics.CONTENT_PADDING,
        tab_group,
    }
end

function PresetsTab:redraw()
    self:buildTab()
    UIManager:setDirty(self.show_parent, UiMetrics.REFRESH_MODE, self.dimen)
end

function PresetsTab:showPage(page_number)
    self.page_number = page_number
    self:redraw()
end

function PresetsTab:chooseProfile(profile)
    self.draft:chooseProfile(profile)
    self:redraw()
end

return PresetsTab
