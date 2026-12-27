-- A button with an icon of fleuron/icons/ before its text, both at the start of the row.
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local IconWidget = require("ui/widget/iconwidget")
local PluginPaths = require("fleuron/core/plugin_paths")
local UiMetrics = require("fleuron/screens/ui_metrics")
local ControlButton = require("fleuron/widgets/control_button")

local IconTextButton = ControlButton:extend{
    icon_name = nil,
    align = "left",
    padding_h = 2 * UiMetrics.CONTENT_PADDING,
    -- Not a background: KOReader's tap highlight would then turn only the text white and hide the icon.
    radius = UiMetrics.BUTTON_RADIUS,
}

-- KOReader's Button takes a text or an icon, not both.
function IconTextButton:init()
    ControlButton.init(self)
    self.label_container[1] = HorizontalGroup:new{
        IconWidget:new{
            file = PluginPaths.buildIconPath(self.icon_name),
            width = UiMetrics.POPUP_ICON_SIZE,
            height = UiMetrics.POPUP_ICON_SIZE,
            alpha = true,
            dim = not self.enabled,
        },
        HorizontalSpan:new{ width = UiMetrics.CONTENT_PADDING },
        self.label_widget,
    }
end

return IconTextButton
