-- The Frame window's Layout tab: whether Apply is for all books or this book, the frame's size and the space around it
-- on each side, with a preview of the page. Without a frame it shows a hint instead of the frame's rows.
local FrameLimits = require("fleuron/core/frame_limits")
local FrameChoiceLabel = require("fleuron/screens/frame_choice_label")
local ProfileDraft = require("fleuron/core/profile_draft")
local UiTexts = require("fleuron/screens/ui_texts")
local SettingsRowsTab = require("fleuron/widgets/settings_rows_tab")
local _ = require("fleuron_i18n").gettext

local FrameLayoutTab = SettingsRowsTab:extend{
    buildChoiceList = FrameChoiceLabel.buildChoiceList,
}

local MARGIN_CONTROLS = {
    { label = UiTexts.SPACE_ABOVE, side = "top" },
    { label = UiTexts.SPACE_BELOW, side = "bottom" },
    { label = _("Space left"), side = "left" },
    { label = _("Space right"), side = "right" },
}

function FrameLayoutTab:buildRows()
    local rows = { self:buildChoiceRow(_("Apply to"), self:buildScopeChoices()) }
    local frame_settings = self.draft:getOrnamentSettings().frame
    if not frame_settings then
        table.insert(rows, self:buildHintRow(_("No frame: choose one in Gallery.")))
        return rows
    end
    table.insert(rows, self:buildStepperRow(UiTexts.SIZE, {
        value = frame_settings.size_percent,
        step = FrameLimits.SIZE_STEP_PERCENT,
        clampValue = FrameLimits.clampSize,
        on_change = function(size_percent) self:changeDraft(ProfileDraft.setFrameSize, size_percent) end,
    }))
    for _index, margin_control in ipairs(MARGIN_CONTROLS) do
        table.insert(rows, self:buildStepperRow(margin_control.label, {
            value = frame_settings.margin_percents[margin_control.side],
            step = FrameLimits.MARGIN_STEP_PERCENT,
            clampValue = FrameLimits.clampMargin,
            on_change = function(margin_percent)
                self:changeDraft(ProfileDraft.setFrameMargin, margin_control.side, margin_percent)
            end,
        }))
    end
    return rows
end

return FrameLayoutTab
