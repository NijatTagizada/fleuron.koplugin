-- What KOReader shows about the plugin in its plugin list: name, description and version.
local _ = require("fleuron_i18n").gettext

return {
    -- Keep `name`: some KOReader releases read a disabled plugin's id from
    -- _meta.lua; without it the plugin cannot be re-enabled there.
    name = "fleuron",
    fullname = _("Fleuron"),
    description = _("Adds printer's ornaments to books: headpieces at chapter starts and tailpieces at chapter ends."),
    version = "1.1.0",
}
