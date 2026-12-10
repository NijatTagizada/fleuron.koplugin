local gettext = require("gettext")

local I18n = {}

function I18n.gettext(msgid)
    return gettext(msgid)
end

return I18n
