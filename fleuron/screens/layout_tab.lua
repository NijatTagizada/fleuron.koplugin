-- The Layout tab: the headpiece's position and the chosen role's ornament size and spacing, with a preview of the
-- page. Changes go to the draft only; the book changes on Apply. A role without an ornament shows a hint instead of
-- the controls.
local Geom = require("ui/geometry")
local LeftContainer = require("ui/widget/container/leftcontainer")
local TextWidget = require("ui/widget/textwidget")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local HeadpiecePosition = require("fleuron/core/headpiece_position")
local OrnamentLimits = require("fleuron/core/ornament_limits")
local OrnamentRole = require("fleuron/core/ornament_role")
local ProfileDraft = require("fleuron/core/profile_draft")
local UiMetrics = require("fleuron/screens/ui_metrics")
local LabeledRow = require("fleuron/widgets/labeled_row")
local PreviewGridTab = require("fleuron/widgets/preview_grid_tab")
local RadioList = require("fleuron/widgets/radio_list")
local ValueStepper = require("fleuron/widgets/value_stepper")
local _ = require("fleuron_i18n").gettext

local LayoutTab = PreviewGridTab:extend{
    column_count = 1,
}

local POSITIONS = { HeadpiecePosition.ABOVE, HeadpiecePosition.BELOW, HeadpiecePosition.BOTH }
local POSITION_TEXTS = {
    [HeadpiecePosition.ABOVE] = _("Above"),
    [HeadpiecePosition.BELOW] = _("Below"),
    [HeadpiecePosition.BOTH] = _("Both"),
}

local SIZE_CONTROLS = {
    { label = _("Size"), field_name = "height_in_em",
      clampValue = OrnamentLimits.clampHeight, setValue = ProfileDraft.setHeight },
    { label = _("Space above"), field_name = "space_above_in_em",
      clampValue = OrnamentLimits.clampSpace, setValue = ProfileDraft.setSpaceAbove },
    { label = _("Space below"), field_name = "space_below_in_em",
      clampValue = OrnamentLimits.clampSpace, setValue = ProfileDraft.setSpaceBelow },
}

local MISSING_ORNAMENT_TEXTS = {
    [OrnamentRole.HEADPIECE] = _("No headpiece: choose one in Gallery."),
    [OrnamentRole.TAILPIECE] = _("No tailpiece: choose one in Gallery."),
}

function LayoutTab:buildPage(page_items)
    local page_group = VerticalGroup:new{ align = "left" }
    for item_index, row in ipairs(page_items) do
        if item_index > 1 then
            table.insert(page_group, VerticalSpan:new{ width = UiMetrics.GAP })
        end
        table.insert(page_group, row)
    end
    return page_group
end

function LayoutTab:buildPositionRow(chosen_position)
    local choices = {}
    for _index, position in ipairs(POSITIONS) do
        table.insert(choices, {
            title = POSITION_TEXTS[position],
            is_selected = position == chosen_position,
            callback = function() self:changeDraft(ProfileDraft.setHeadpiecePosition, position) end,
        })
    end
    return LabeledRow:new{
        width = self.inner_width,
        label = _("Position"),
        buildControl = function(max_width)
            return RadioList:new{
                max_width = max_width,
                minimum_height = UiMetrics.LAYOUT_ROW_HEIGHT,
                choices = choices,
            }
        end,
    }
end

function LayoutTab:buildSizeRow(size_control, ornament)
    return LabeledRow:new{
        width = self.inner_width,
        label = size_control.label,
        buildControl = function()
            return ValueStepper:new{
                value = ornament[size_control.field_name],
                step = OrnamentLimits.STEP_IN_EM,
                clampValue = size_control.clampValue,
                on_change = function(value) self:changeDraft(size_control.setValue, self.focus_role, value) end,
                show_parent = self.show_parent,
            }
        end,
    }
end

function LayoutTab:buildMissingOrnamentHint()
    return LeftContainer:new{
        dimen = Geom:new{ w = self.inner_width, h = UiMetrics.LAYOUT_ROW_HEIGHT },
        TextWidget:new{
            text = MISSING_ORNAMENT_TEXTS[self.focus_role],
            face = UiMetrics.getFace(UiMetrics.CONTROL_FONT_SIZE),
            max_width = self.inner_width,
        },
    }
end

-- Also sets row_height, which the pages are counted with, to the highest row: long position texts take two lines.
function LayoutTab:buildItems()
    local rows = self:buildRows()
    self.row_height = 0
    for _index, row in ipairs(rows) do
        self.row_height = math.max(self.row_height, row:getSize().h)
    end
    return rows
end

function LayoutTab:buildRows()
    local ornament = self.draft:getOrnamentSettings()[self.focus_role]
    if not ornament then
        return { self:buildMissingOrnamentHint() }
    end
    local rows = {}
    if self.focus_role == OrnamentRole.HEADPIECE then
        table.insert(rows, self:buildPositionRow(ornament.position))
    end
    for _index, size_control in ipairs(SIZE_CONTROLS) do
        table.insert(rows, self:buildSizeRow(size_control, ornament))
    end
    return rows
end

-- Calls the ProfileDraft setter with the given arguments, then redraws the preview and the controls.
function LayoutTab:changeDraft(setValue, ...)
    setValue(self.draft, ...)
    self:redraw()
end

return LayoutTab
