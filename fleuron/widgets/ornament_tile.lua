-- A choice box with an ornament image above a label. Used for preset cards and Gallery cells.
local CenterContainer = require("ui/widget/container/centercontainer")
local Geom = require("ui/geometry")
local TextWidget = require("ui/widget/textwidget")
local VerticalGroup = require("ui/widget/verticalgroup")
local UiMetrics = require("fleuron/screens/ui_metrics")
local ChoiceBox = require("fleuron/widgets/choice_box")

local OrnamentTile = ChoiceBox:extend{
    label = nil,
}

function OrnamentTile:buildContent(inner_width, inner_height)
    local label_widget = TextWidget:new{
        text = self:markChosen(self.label),
        face = UiMetrics.getFace(UiMetrics.LABEL_FONT_SIZE),
        bold = self.is_selected,
        max_width = inner_width,
    }
    local label_height = label_widget:getSize().h
    return VerticalGroup:new{
        self:buildImage(inner_width, inner_height - label_height),
        CenterContainer:new{ dimen = Geom:new{ w = inner_width, h = label_height }, label_widget },
    }
end

return OrnamentTile
