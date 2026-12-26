-- Choices of which one is chosen, under each other or side by side in equal parts of the width. With max_width instead
-- of width they stand side by side, each as wide as its text, or in equal parts of max_width when that is too wide.
-- choices: list of { title, detail, is_selected, is_checkbox, callback } (see RadioButton).
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local VerticalGroup = require("ui/widget/verticalgroup")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local LayoutMath = require("fleuron/core/layout_math")
local UiMetrics = require("fleuron/screens/ui_metrics")
local RadioButton = require("fleuron/widgets/radio_button")

local RadioList = WidgetContainer:extend{
    width = nil,
    max_width = nil,
    is_stacked = true,
    minimum_height = nil,
    choices = nil,
}

function RadioList:init()
    if self.max_width then
        self[1] = self:buildRow({}, 2 * UiMetrics.GAP)
        if self[1]:getSize().w > self.max_width then
            self[1] = self:buildEqualRow(self.max_width)
        end
    elseif self.is_stacked then
        self[1] = self:buildStack()
    else
        self[1] = self:buildEqualRow(self.width)
    end
end

function RadioList:buildButton(choice, button_width)
    return RadioButton:new{
        width = button_width,
        minimum_height = self.minimum_height,
        title = choice.title,
        detail = choice.detail,
        is_selected = choice.is_selected,
        is_checkbox = choice.is_checkbox,
        callback = choice.callback,
    }
end

function RadioList:buildStack()
    local button_group = VerticalGroup:new{}
    for _index, choice in ipairs(self.choices) do
        table.insert(button_group, self:buildButton(choice, self.width))
    end
    return button_group
end

-- A choice without a width in button_widths is as wide as its text.
function RadioList:buildRow(button_widths, gap)
    local button_group = HorizontalGroup:new{}
    for choice_index, choice in ipairs(self.choices) do
        if choice_index > 1 then
            table.insert(button_group, HorizontalSpan:new{ width = gap })
        end
        table.insert(button_group, self:buildButton(choice, button_widths[choice_index]))
    end
    return button_group
end

function RadioList:buildEqualRow(width)
    return self:buildRow(LayoutMath.splitWidth(width, #self.choices, 0), 0)
end

return RadioList
