-- Page buttons under a card grid: « ‹ page / count › ». A button that would not change the page is disabled;
-- a press calls on_page_change(page_number) and the owner redraws.
local HorizontalGroup = require("ui/widget/horizontalgroup")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local LayoutMath = require("fleuron/core/layout_math")
local Pagination = require("fleuron/core/pagination")
local ControlButton = require("fleuron/widgets/control_button")
local ControlValue = require("fleuron/widgets/control_value")
local _ = require("fleuron_i18n").gettext
local T = require("ffi/util").template

local PageNavigator = WidgetContainer:extend{
    width = nil,
    page_number = nil,
    page_count = nil,
    on_page_change = nil,
    show_parent = nil,
}

local PART_COUNT = 5

function PageNavigator:buildPageButton(text, target_page, button_width)
    return ControlButton:new{
        text = text,
        width = button_width,
        bordersize = 0,
        enabled = target_page ~= self.page_number,
        show_parent = self.show_parent,
        callback = function() self.on_page_change(target_page) end,
    }
end

function PageNavigator:init()
    local first_width, previous_width, counter_width, next_width, last_width =
        unpack(LayoutMath.splitWidth(self.width, PART_COUNT, 0))
    self[1] = HorizontalGroup:new{
        self:buildPageButton("«", 1, first_width),
        self:buildPageButton("‹", Pagination.stepPage(self.page_number, self.page_count, -1), previous_width),
        ControlValue:new{ width = counter_width, text = T(_("%1 / %2"), self.page_number, self.page_count) },
        self:buildPageButton("›", Pagination.stepPage(self.page_number, self.page_count, 1), next_width),
        self:buildPageButton("»", self.page_count, last_width),
    }
end

return PageNavigator
