-- Asks for a custom profile's name, with the keyboard open.
local InputDialog = require("ui/widget/inputdialog")
local UIManager = require("ui/uimanager")
local util = require("util")
local UiTexts = require("fleuron/screens/ui_texts")
local _ = require("fleuron_i18n").gettext

local ProfileNameDialog = {}

-- The box starts with name ("" for a new profile); on_save(name) gets the name trimmed; Save does nothing while
-- the name is empty.
function ProfileNameDialog.show(title, name, on_save)
    local dialog
    dialog = InputDialog:new{
        title = title,
        input = name,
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
                        local new_name = util.trim(dialog:getInputText())
                        if new_name == "" then
                            return
                        end
                        UIManager:close(dialog)
                        on_save(new_name)
                    end,
                },
            },
        },
    }
    UIManager:show(dialog)
    dialog:onShowKeyboard()
end

return ProfileNameDialog
