-- Base of the Layout tabs: PreviewGridTab whose items are rows, each a label and a control. Changes go to the draft
-- only. A tab defines buildRows() from the row builders here.
local Geom = require("ui/geometry")
local LeftContainer = require("ui/widget/container/leftcontainer")
local TextWidget = require("ui/widget/textwidget")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local FrameLimits = require("fleuron/core/frame_limits")
local UiMetrics = require("fleuron/screens/ui_metrics")
local LabeledRow = require("fleuron/widgets/labeled_row")
local PreviewGridTab = require("fleuron/widgets/preview_grid_tab")
local RadioList = require("fleuron/widgets/radio_list")
local ValueStepper = require("fleuron/widgets/value_stepper")
local _ = require("fleuron_i18n").gettext

local SettingsRowsTab = PreviewGridTab:extend{
    column_count = 1,
}

function SettingsRowsTab:buildPage(page_items)
    local page_group = VerticalGroup:new{ align = "left" }
    for item_index, row in ipairs(page_items) do
        if item_index > 1 then
            table.insert(page_group, VerticalSpan:new{ width = UiMetrics.GAP })
        end
        table.insert(page_group, row)
    end
    return page_group
end

-- Also sets row_height, which the pages are counted with, to the highest row: long choice texts take two lines.
function SettingsRowsTab:buildItems()
    local rows = self:buildRows()
    self.row_height = 0
    for _index, row in ipairs(rows) do
        self.row_height = math.max(self.row_height, row:getSize().h)
    end
    return rows
end

-- choices: as RadioList takes them.
function SettingsRowsTab:buildChoiceRow(label, choices)
    return LabeledRow:new{
        width = self.inner_width,
        label = label,
        buildControl = function(max_width)
            return RadioList:new{
                max_width = max_width,
                minimum_height = UiMetrics.LAYOUT_ROW_HEIGHT,
                choices = choices,
            }
        end,
    }
end

-- Whether Apply is for all books or this book.
function SettingsRowsTab:buildScopeRow()
    return self:buildChoiceRow(_("Apply to"), self:buildScopeChoices())
end

-- stepper_options: value, step, clampValue and on_change of a ValueStepper.
function SettingsRowsTab:buildStepperRow(label, stepper_options)
    stepper_options.show_parent = self.show_parent
    return LabeledRow:new{
        width = self.inner_width,
        label = label,
        buildControl = function() return ValueStepper:new(stepper_options) end,
    }
end

-- The space between the page's edge and a frame or corner.
function SettingsRowsTab:buildMarginRow(label, margin_percent, on_change)
    return self:buildStepperRow(label, {
        value = margin_percent,
        step = FrameLimits.MARGIN_STEP_PERCENT,
        clampValue = FrameLimits.clampMargin,
        on_change = on_change,
    })
end

function SettingsRowsTab:buildHintRow(text)
    return LeftContainer:new{
        dimen = Geom:new{ w = self.inner_width, h = UiMetrics.LAYOUT_ROW_HEIGHT },
        TextWidget:new{
            text = text,
            face = UiMetrics.getFace(UiMetrics.CONTROL_FONT_SIZE),
            max_width = self.inner_width,
        },
    }
end

-- Calls the ProfileDraft setter with the given arguments, then redraws the preview and the controls.
function SettingsRowsTab:changeDraft(setValue, ...)
    setValue(self.draft, ...)
    self:redraw()
end

return SettingsRowsTab
