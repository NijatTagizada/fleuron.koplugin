-- The settings window's tabs, sharing the width equally; the chosen one is bold with a line under it.
-- A tap on another tab calls on_choose(tab_index) and the owner redraws; a tap on the chosen one does nothing.
local Blitbuffer = require("ffi/blitbuffer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local LineWidget = require("ui/widget/linewidget")
local VerticalGroup = require("ui/widget/verticalgroup")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local LayoutMath = require("fleuron/core/layout_math")
local UiMetrics = require("fleuron/screens/ui_metrics")
local ControlButton = require("fleuron/widgets/control_button")

local TabRow = WidgetContainer:extend{
    width = nil,
    titles = nil,
    selected_index = nil,
    on_choose = nil,
    show_parent = nil,
}

function TabRow:init()
    local tab_group = HorizontalGroup:new{}
    for tab_index, tab_width in ipairs(LayoutMath.splitWidth(self.width, #self.titles, 0)) do
        table.insert(tab_group, self:buildTab(tab_index, tab_width))
    end
    self[1] = tab_group
end

-- Every tab keeps the room of the line, so the titles stay at the same height.
function TabRow:buildTab(tab_index, tab_width)
    local is_selected = tab_index == self.selected_index
    local tab_button = ControlButton:new{
        text = self.titles[tab_index],
        width = tab_width,
        height = UiMetrics.TAB_HEIGHT,
        bordersize = 0,
        radius = 0,
        text_font_bold = is_selected,
        show_parent = self.show_parent,
        callback = function() self:choose(tab_index) end,
    }
    return VerticalGroup:new{
        tab_button,
        LineWidget:new{
            dimen = Geom:new{ w = tab_button.label_widget:getSize().w, h = UiMetrics.SELECTED_LINE_THICKNESS },
            background = is_selected and Blitbuffer.COLOR_BLACK or Blitbuffer.COLOR_WHITE,
        },
    }
end

function TabRow:choose(tab_index)
    if tab_index == self.selected_index then
        return
    end
    self.selected_index = tab_index
    self:init()
    self.on_choose(tab_index)
end

return TabRow
