-- A row of equally wide choices with exactly one chosen.
-- Two looks: STYLE.TABS (chosen text bold and underlined, a gray line under the row) for the window's tabs, and
-- STYLE.SEGMENTED (one frame split by thin lines, the chosen part black) for options such as All books | This book.
-- A tap always redraws the row: KOReader's tap highlight clears the invert flag the chosen segment is drawn with.
-- Only a changed choice calls on_choose(choice_index); the owner redraws the rest.
local Blitbuffer = require("ffi/blitbuffer")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local InputContainer = require("ui/widget/container/inputcontainer")
local LineWidget = require("ui/widget/linewidget")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local LayoutMath = require("fleuron/core/layout_math")
local UiMetrics = require("fleuron/screens/ui_metrics")
local ControlButton = require("fleuron/widgets/control_button")
local SeparatorLine = require("fleuron/widgets/separator_line")

local ChoiceRow = InputContainer:extend{
    width = nil,
    height = UiMetrics.TOUCH_TARGET_HEIGHT,
    choice_texts = nil,
    selected_index = 1,
    style = nil,
    on_choose = nil,
    show_parent = nil,
}

ChoiceRow.STYLE = {
    TABS = "tabs",
    SEGMENTED = "segmented",
}

-- The selected_index for a row made from values: where value is in the list, or 1 when it is not there.
function ChoiceRow.findChoiceIndex(values, value)
    for value_index, listed_value in ipairs(values) do
        if listed_value == value then
            return value_index
        end
    end
    return 1
end

local function buildLine(width, height, color)
    return LineWidget:new{ dimen = Geom:new{ w = width, h = height }, background = color }
end

function ChoiceRow:init()
    self.style = self.style or ChoiceRow.STYLE.TABS
    self:buildRow()
end

function ChoiceRow:isTabStyle()
    return self.style == ChoiceRow.STYLE.TABS
end

function ChoiceRow:isSelected(choice_index)
    return choice_index == self.selected_index
end

function ChoiceRow:buildChoiceButton(choice_index, choice_width)
    return ControlButton:new{
        text = self.choice_texts[choice_index],
        width = choice_width,
        height = self.height,
        bordersize = 0,
        radius = 0,
        text_font_bold = self:isSelected(choice_index),
        preselect = self:isSelected(choice_index) and not self:isTabStyle(),
        show_parent = self.show_parent,
        callback = function() self:choose(choice_index) end,
    }
end

-- Tabs: each choice above its underline (black when chosen), a gray line under the whole row.
function ChoiceRow:buildTabs()
    local tab_group = HorizontalGroup:new{}
    for choice_index, choice_width in ipairs(LayoutMath.splitWidth(self.width, #self.choice_texts, 0)) do
        table.insert(tab_group, VerticalGroup:new{
            self:buildChoiceButton(choice_index, choice_width),
            buildLine(choice_width, UiMetrics.SELECTED_LINE_THICKNESS,
                self:isSelected(choice_index) and Blitbuffer.COLOR_BLACK or Blitbuffer.COLOR_WHITE),
        })
    end
    return VerticalGroup:new{
        tab_group,
        SeparatorLine:new{ width = self.width },
    }
end

-- Segments: one frame around all choices, thin lines between them.
function ChoiceRow:buildSegments()
    local inner_width = self.width - 2 * UiMetrics.BORDER
    local segment_group = HorizontalGroup:new{}
    for choice_index, choice_width in ipairs(LayoutMath.splitWidth(inner_width, #self.choice_texts, UiMetrics.BORDER)) do
        local segment_button = self:buildChoiceButton(choice_index, choice_width)
        if choice_index > 1 then
            table.insert(segment_group, buildLine(UiMetrics.BORDER, segment_button:getSize().h, Blitbuffer.COLOR_BLACK))
        end
        table.insert(segment_group, segment_button)
    end
    return FrameContainer:new{
        bordersize = UiMetrics.BORDER,
        radius = 0,
        padding = 0,
        segment_group,
    }
end

function ChoiceRow:buildRow()
    self[1] = self:isTabStyle() and self:buildTabs() or self:buildSegments()
end

function ChoiceRow:choose(choice_index)
    local is_changed = choice_index ~= self.selected_index
    self.selected_index = choice_index
    self:buildRow()
    UIManager:setDirty(self.show_parent, UiMetrics.REFRESH_MODE, self.dimen)
    if is_changed then
        self.on_choose(choice_index)
    end
end

return ChoiceRow
