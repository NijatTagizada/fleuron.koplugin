-- The Corners window's Layout tab: whether Apply is for all books or this book, and the chosen corner's flips, size
-- and space to its two edges of the page, with a preview of the page. An empty corner shows a hint instead of its rows.
local CornerChoices = require("fleuron/screens/corner_choices")
local CornerLayout = require("fleuron/core/corner_layout")
local CornerLimits = require("fleuron/core/corner_limits")
local ProfileDraft = require("fleuron/core/profile_draft")
local UiTexts = require("fleuron/screens/ui_texts")
local SettingsRowsTab = require("fleuron/widgets/settings_rows_tab")
local _ = require("fleuron_i18n").gettext

local CornerLayoutTab = SettingsRowsTab:extend{
    buildChoices = CornerChoices.buildChoices,
}

function CornerLayoutTab:buildFlipChoice(title, is_flipped, setFlipped)
    return {
        title = title,
        is_checkbox = true,
        is_selected = is_flipped,
        callback = function() self:changeDraft(setFlipped, self.focus_role, not is_flipped) end,
    }
end

function CornerLayoutTab:addCornerRows(rows, corner)
    table.insert(rows, self:buildChoiceRow(_("Flip"), {
        self:buildFlipChoice("↔ " .. _("Horizontal"), corner.is_flipped_horizontally,
            ProfileDraft.setCornerFlippedHorizontally),
        self:buildFlipChoice("↕ " .. _("Vertical"), corner.is_flipped_vertically,
            ProfileDraft.setCornerFlippedVertically),
    }))
    table.insert(rows, self:buildStepperRow(UiTexts.SIZE, {
        value = corner.size_percent,
        step = CornerLimits.SIZE_STEP_PERCENT,
        clampValue = CornerLimits.clampSize,
        on_change = function(size_percent)
            self:changeDraft(ProfileDraft.setCornerSize, self.focus_role, size_percent)
        end,
    }))
    local position = CornerLayout.findPosition(self.focus_role)
    table.insert(rows, self:buildMarginRow(position.is_bottom and UiTexts.SPACE_BELOW or UiTexts.SPACE_ABOVE,
        corner.vertical_margin_percent, function(margin_percent)
            self:changeDraft(ProfileDraft.setCornerVerticalMargin, self.focus_role, margin_percent)
        end))
    table.insert(rows, self:buildMarginRow(position.is_right and UiTexts.SPACE_RIGHT or UiTexts.SPACE_LEFT,
        corner.horizontal_margin_percent, function(margin_percent)
            self:changeDraft(ProfileDraft.setCornerHorizontalMargin, self.focus_role, margin_percent)
        end))
end

function CornerLayoutTab:buildRows()
    local rows = { self:buildScopeRow() }
    local corners = self.draft:getOrnamentSettings().corners
    local corner = corners and corners[self.focus_role]
    if corner then
        self:addCornerRows(rows, corner)
    else
        table.insert(rows, self:buildHintRow(_("Empty corner: choose an ornament in Gallery.")))
    end
    return rows
end

return CornerLayoutTab
