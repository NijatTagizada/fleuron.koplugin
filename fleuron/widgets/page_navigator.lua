-- Page buttons under a card grid: « ‹ page / count › ». A button that would not change the page is disabled;
-- a press calls on_page_change(page_number) and the owner redraws.
local Button = require("ui/widget/button")
local CenterContainer = require("ui/widget/container/centercontainer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local TextWidget = require("ui/widget/textwidget")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local LayoutMath = require("fleuron/layout_math")
local UiMetrics = require("fleuron/ui_metrics")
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
    return Button:new{
        text = text,
        width = button_width,
        height = UiMetrics.TOUCH_TARGET_HEIGHT,
        bordersize = 0,
        text_font_size = UiMetrics.CONTROL_FONT_SIZE,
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
        self:buildPageButton("‹", math.max(1, self.page_number - 1), previous_width),
        CenterContainer:new{
            dimen = Geom:new{ w = counter_width, h = UiMetrics.TOUCH_TARGET_HEIGHT },
            TextWidget:new{
                text = T(_("%1 / %2"), self.page_number, self.page_count),
                face = UiMetrics.getFace(UiMetrics.CONTROL_FONT_SIZE),
                bold = true,
                max_width = counter_width,
            },
        },
        self:buildPageButton("›", math.min(self.page_count, self.page_number + 1), next_width),
        self:buildPageButton("»", self.page_count, last_width),
    }
end

return PageNavigator
