-- The Ornaments window's Layout tab: whether Apply is for all books or this book, the headpiece's position and the
-- chosen role's ornament size and spacing, with a preview of the page. A role without an ornament shows a hint instead
-- of its rows.
local HeadpiecePosition = require("fleuron/core/headpiece_position")
local OrnamentLimits = require("fleuron/core/ornament_limits")
local OrnamentRole = require("fleuron/core/ornament_role")
local ProfileDraft = require("fleuron/core/profile_draft")
local UiTexts = require("fleuron/screens/ui_texts")
local SettingsRowsTab = require("fleuron/widgets/settings_rows_tab")
local _ = require("fleuron_i18n").gettext

local LayoutTab = SettingsRowsTab:extend{}

local POSITIONS = { HeadpiecePosition.ABOVE, HeadpiecePosition.BELOW, HeadpiecePosition.BOTH }
local POSITION_TEXTS = {
    [HeadpiecePosition.ABOVE] = _("Above"),
    [HeadpiecePosition.BELOW] = _("Below"),
    [HeadpiecePosition.BOTH] = _("Both"),
}

local SIZE_CONTROLS = {
    { label = UiTexts.SIZE, field_name = "height_in_em",
      clampValue = OrnamentLimits.clampHeight, setValue = ProfileDraft.setHeight },
    { label = UiTexts.SPACE_ABOVE, field_name = "space_above_in_em",
      clampValue = OrnamentLimits.clampSpace, setValue = ProfileDraft.setSpaceAbove },
    { label = UiTexts.SPACE_BELOW, field_name = "space_below_in_em",
      clampValue = OrnamentLimits.clampSpace, setValue = ProfileDraft.setSpaceBelow },
}

local MISSING_ORNAMENT_TEXTS = {
    [OrnamentRole.HEADPIECE] = _("No headpiece: choose one in Gallery."),
    [OrnamentRole.TAILPIECE] = _("No tailpiece: choose one in Gallery."),
}

function LayoutTab:buildPositionRow(chosen_position)
    local choices = {}
    for _index, position in ipairs(POSITIONS) do
        table.insert(choices, {
            title = POSITION_TEXTS[position],
            is_selected = position == chosen_position,
            callback = function() self:changeDraft(ProfileDraft.setHeadpiecePosition, position) end,
        })
    end
    return self:buildChoiceRow(_("Position"), choices)
end

function LayoutTab:buildSizeRow(size_control, ornament)
    return self:buildStepperRow(size_control.label, {
        value = ornament[size_control.field_name],
        step = OrnamentLimits.STEP_IN_EM,
        clampValue = size_control.clampValue,
        on_change = function(value) self:changeDraft(size_control.setValue, self.focus_role, value) end,
    })
end

function LayoutTab:buildRows()
    local rows = { self:buildScopeRow() }
    local ornament = self.draft:getOrnamentSettings()[self.focus_role]
    if not ornament then
        table.insert(rows, self:buildHintRow(MISSING_ORNAMENT_TEXTS[self.focus_role]))
        return rows
    end
    if self.focus_role == OrnamentRole.HEADPIECE then
        table.insert(rows, self:buildPositionRow(ornament.position))
    end
    for _index, size_control in ipairs(SIZE_CONTROLS) do
        table.insert(rows, self:buildSizeRow(size_control, ornament))
    end
    return rows
end

return LayoutTab
