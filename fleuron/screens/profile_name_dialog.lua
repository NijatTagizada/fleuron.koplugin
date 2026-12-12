-- Asks for the name of a new custom profile, with the keyboard open.
local InputDialog = require("ui/widget/inputdialog")
local UIManager = require("ui/uimanager")
local util = require("util")
local UiTexts = require("fleuron/screens/ui_texts")
local _ = require("fleuron_i18n").gettext

local ProfileNameDialog = {}

-- on_save(name) gets the name trimmed; Save does nothing while the name is empty.
function ProfileNameDialog.show(on_save)
    local dialog
    dialog = InputDialog:new{
        title = _("Save as profile"),
        input_hint = _("Profile name"),
        buttons = {
            {
                {
                    text = UiTexts.CANCEL,
                    id = "close",
                    callback = function() UIManager:close(dialog) end,
                },
                {
                    text = _("Save"),
                    is_enter_default = true,
                    callback = function()
                        local name = util.trim(dialog:getInputText())
                        if name == "" then
                            return
                        end
                        UIManager:close(dialog)
                        on_save(name)
                    end,
                },
            },
        },
    }
    UIManager:show(dialog)
    dialog:onShowKeyboard()
end

return ProfileNameDialog
