-- Row of equally wide tabs under the title bar (the last tab takes the pixels left over by rounding). The chosen tab is bold and underlined; one tab is always chosen.
-- on_select_tab(tab_index) runs only when the choice changes; the owner redraws what the tab shows.
local Blitbuffer = require("ffi/blitbuffer")
local Button = require("ui/widget/button")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local LineWidget = require("ui/widget/linewidget")
local VerticalGroup = require("ui/widget/verticalgroup")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local UiMetrics = require("fleuron/ui_metrics")

local TabBar = WidgetContainer:extend {
    width = nil,
    tab_titles = nil,
    selected_index = 1,
    on_select_tab = nil,
    show_parent = nil,
}

local function buildLine(width, height, color)
    return LineWidget:new { dimen = Geom:new { w = width, h = height }, background = color }
end

function TabBar:init()
    self:buildTabs()
end

function TabBar:buildTabs()
    local tab_count = #self.tab_titles
    local regular_tab_width = math.floor(self.width / tab_count)
    local tab_row = HorizontalGroup:new {}
    for tab_index, tab_title in ipairs(self.tab_titles) do
        local is_selected = tab_index == self.selected_index
        local tab_width = tab_index == tab_count and self.width - regular_tab_width * (tab_count - 1) or
        regular_tab_width
        table.insert(tab_row, VerticalGroup:new {
            Button:new {
                text = tab_title,
                width = tab_width,
                height = UiMetrics.TAB_HEIGHT,
                bordersize = 0,
                radius = 0,
                text_font_size = UiMetrics.TAB_FONT_SIZE,
                text_font_bold = is_selected,
                show_parent = self.show_parent,
                callback = function() self:selectTab(tab_index) end,
            },
            buildLine(tab_width, UiMetrics.SELECTED_TAB_LINE_HEIGHT,
                is_selected and Blitbuffer.COLOR_BLACK or Blitbuffer.COLOR_WHITE),
        })
    end
    self[1] = VerticalGroup:new {
        tab_row,
        buildLine(self.width, UiMetrics.SEPARATOR_LINE_HEIGHT, Blitbuffer.COLOR_DARK_GRAY),
    }
end

function TabBar:selectTab(tab_index)
    if tab_index == self.selected_index then
        return
    end
    self.selected_index = tab_index
    self:buildTabs()
    self.on_select_tab(tab_index)
end

return TabBar
