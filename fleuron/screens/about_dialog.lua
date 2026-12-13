-- The About box: the plugin's name, version, description and project page.
-- plugin_info: the fields KOReader copies from _meta.lua onto the plugin (fullname, version, description).
local UIManager = require("ui/uimanager")
local UiTexts = require("fleuron/screens/ui_texts")
local PopupDialog = require("fleuron/widgets/popup_dialog")

local AboutDialog = {}

local PROJECT_URL = "https://github.com/NijatTagizada/fleuron.koplugin"

function AboutDialog.show(plugin_info)
    UIManager:show(PopupDialog:new{
        title = plugin_info.fullname,
        message = table.concat({ "v" .. plugin_info.version, plugin_info.description, PROJECT_URL }, "\n\n"),
        button_rows = { { { text = UiTexts.OK } } },
    })
end

return AboutDialog
