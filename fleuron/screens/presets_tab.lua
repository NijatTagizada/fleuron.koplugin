-- The Presets tab: whether the choice is for all books or this book, a preview of the whole page, and a card for
-- Off and every profile. A card tap changes only the draft and this tab; the book changes on Apply. Holding a card
-- calls on_profile_hold(profile), with nil for Off.
local PresetCards = require("fleuron/screens/preset_cards")
local UiMetrics = require("fleuron/screens/ui_metrics")
local PreviewGridTab = require("fleuron/widgets/preview_grid_tab")
local _ = require("fleuron_i18n").gettext

local PresetsTab = PreviewGridTab:extend{
    minimum_column_width = UiMetrics.MINIMUM_PRESET_CARD_WIDTH,
    ordered_profiles = nil,
    is_for_all_books = true,
    on_scope_change = nil,
    on_profile_hold = nil,
}

function PresetsTab:buildChoices()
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

function PresetsTab:chooseScope(is_for_all_books)
    self.is_for_all_books = is_for_all_books
    self.on_scope_change(is_for_all_books)
    self:redraw()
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
