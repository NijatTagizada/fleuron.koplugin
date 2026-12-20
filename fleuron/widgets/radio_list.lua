-- Choices of which one is chosen, under each other or side by side in equal parts of the width.
-- choices: list of { title, detail, is_selected, callback } (see RadioButton).
local HorizontalGroup = require("ui/widget/horizontalgroup")
local VerticalGroup = require("ui/widget/verticalgroup")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local LayoutMath = require("fleuron/core/layout_math")
local RadioButton = require("fleuron/widgets/radio_button")

local RadioList = WidgetContainer:extend{
    width = nil,
    is_stacked = true,
    choices = nil,
}

function RadioList:init()
    local button_widths = LayoutMath.splitWidth(self.width, #self.choices, 0)
    local button_group = self.is_stacked and VerticalGroup:new{} or HorizontalGroup:new{}
    for choice_index, choice in ipairs(self.choices) do
        table.insert(button_group, RadioButton:new{
            width = self.is_stacked and self.width or button_widths[choice_index],
            title = choice.title,
            detail = choice.detail,
            is_selected = choice.is_selected,
            callback = choice.callback,
        })
    end
    self[1] = button_group
end

return RadioList
