-- A row of equally wide choices with exactly one chosen.
-- Two looks: STYLE.TABS (chosen text bold and underlined, a gray line under the row) for the window's tabs, and
-- STYLE.SEGMENTED (framed buttons, the chosen one black) for options such as All books | This book.
-- When the choice changes the row redraws itself and calls on_choose(choice_index); the owner redraws the rest.
local Blitbuffer = require("ffi/blitbuffer")
local Button = require("ui/widget/button")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local InputContainer = require("ui/widget/container/inputcontainer")
local LineWidget = require("ui/widget/linewidget")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local LayoutMath = require("fleuron/layout_math")
local UiMetrics = require("fleuron/ui_metrics")

local ChoiceRow = InputContainer:extend{
    width = nil,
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

local function buildLine(width, height, color)
    return LineWidget:new{ dimen = Geom:new{ w = width, h = height }, background = color }
end

function ChoiceRow:init()
    self.style = self.style or ChoiceRow.STYLE.TABS
    self:buildRow()
end

function ChoiceRow:buildChoiceButton(choice_index, choice_width)
    local is_selected = choice_index == self.selected_index
    local is_tab = self.style == ChoiceRow.STYLE.TABS
    return Button:new{
        text = self.choice_texts[choice_index],
        width = choice_width,
        height = UiMetrics.TOUCH_TARGET_HEIGHT,
        bordersize = is_tab and 0 or UiMetrics.TILE_BORDER,
        radius = 0,
        text_font_size = UiMetrics.CONTROL_FONT_SIZE,
        text_font_bold = is_selected,
        preselect = is_selected and not is_tab,
        show_parent = self.show_parent,
        callback = function() self:choose(choice_index) end,
    }
end

function ChoiceRow:buildRow()
    local is_tab = self.style == ChoiceRow.STYLE.TABS
    local choice_widths = LayoutMath.splitWidth(self.width, #self.choice_texts, 0)
    local choice_group = HorizontalGroup:new{}
    for choice_index, choice_width in ipairs(choice_widths) do
        local choice_button = self:buildChoiceButton(choice_index, choice_width)
        if is_tab then
            local is_selected = choice_index == self.selected_index
            choice_button = VerticalGroup:new{
                choice_button,
                buildLine(choice_width, UiMetrics.SELECTED_TAB_LINE_HEIGHT,
                    is_selected and Blitbuffer.COLOR_BLACK or Blitbuffer.COLOR_WHITE),
            }
        end
        table.insert(choice_group, choice_button)
    end
    if is_tab then
        self[1] = VerticalGroup:new{
            choice_group,
            buildLine(self.width, UiMetrics.SEPARATOR_LINE_HEIGHT, Blitbuffer.COLOR_DARK_GRAY),
        }
    else
        self[1] = choice_group
    end
end

function ChoiceRow:choose(choice_index)
    if choice_index == self.selected_index then
        return
    end
    self.selected_index = choice_index
    self:buildRow()
    UIManager:setDirty(self.show_parent, UiMetrics.REFRESH_MODE, self.dimen)
    self.on_choose(choice_index)
end

return ChoiceRow
