-- The Presets tab: whether the choice is for all books or this book, a preview of the whole page, and a card for
-- Off and every profile. A card tap changes only the draft and this tab; the book changes on Apply. Holding a card
-- calls on_profile_hold(profile), with nil for Off.
local PresetCards = require("fleuron/screens/preset_cards")
local UiMetrics = require("fleuron/screens/ui_metrics")
local ChoiceRow = require("fleuron/widgets/choice_row")
local LabeledRow = require("fleuron/widgets/labeled_row")
local PreviewGridTab = require("fleuron/widgets/preview_grid_tab")
local _ = require("fleuron_i18n").gettext

local PresetsTab = PreviewGridTab:extend{
    minimum_column_width = UiMetrics.MINIMUM_PRESET_CARD_WIDTH,
    ordered_profiles = nil,
    is_for_all_books = true,
    on_scope_change = nil,
    on_profile_hold = nil,
}

local ALL_BOOKS_INDEX, THIS_BOOK_INDEX = 1, 2
local SCOPE_TEXTS = {
    [ALL_BOOKS_INDEX] = _("All books"),
    [THIS_BOOK_INDEX] = _("This book"),
}

function PresetsTab:buildHeader()
    return LabeledRow:new{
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
end

function PresetsTab:buildItems()
    return PresetCards.buildCards(self.ordered_profiles, self.draft:getSourceProfileId(),
        function(profile) self:chooseProfile(profile) end, self.on_profile_hold)
end

function PresetsTab:chooseProfile(profile)
    self.draft:chooseProfile(profile)
    self:redraw()
end

return PresetsTab
