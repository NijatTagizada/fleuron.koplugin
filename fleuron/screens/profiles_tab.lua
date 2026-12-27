-- The Profiles window's content: whether the choice is for all books or this book, then a card for Off and every
-- profile, each a small page with all of the profile's ornaments. A card tap changes only the draft; holding a card
-- calls on_profile_hold(profile), with nil for Off.
local Screen = require("device").screen
local LayoutMath = require("fleuron/core/layout_math")
local ProfileCatalog = require("fleuron/core/profile_catalog")
local ProfileDraft = require("fleuron/core/profile_draft")
local ProfileResolver = require("fleuron/core/profile_resolver")
local UiMetrics = require("fleuron/screens/ui_metrics")
local PreviewGridTab = require("fleuron/widgets/preview_grid_tab")

local ProfilesTab = PreviewGridTab:extend{
    minimum_column_width = UiMetrics.MINIMUM_PROFILE_CARD_WIDTH,
    is_preview_shown = false,
    ordered_profiles = nil,
    on_profile_hold = nil,
}

function ProfilesTab:buildChoices()
    return self:buildScopeChoices()
end

-- Also sets row_height: a card has the screen's shape, like the page on it.
function ProfilesTab:buildItems()
    local card_width = LayoutMath.splitWidth(self.inner_width, self.column_count, UiMetrics.GAP)[1]
    self.row_height = math.floor(card_width * Screen:getHeight() / Screen:getWidth())
    local cards = { self:buildCard(nil) }
    for _index, profile in ipairs(self.ordered_profiles) do
        table.insert(cards, self:buildCard(profile))
    end
    return cards
end

function ProfilesTab:buildCard(profile)
    return {
        preview_settings = ProfileDraft.new(profile):getOrnamentSettings(),
        label = ProfileCatalog.findDisplayName(profile),
        is_selected = ProfileResolver.findProfileId(profile) == self.draft:getSourceProfileId(),
        callback = function() self:chooseProfile(profile) end,
        hold_callback = function() self.on_profile_hold(profile) end,
    }
end

function ProfilesTab:chooseProfile(profile)
    self.draft:chooseProfile(profile)
    self:redraw()
end

return ProfilesTab
