local _ = require("fleuron_i18n").gettext

return {
    -- Keep `name`: some KOReader releases read a disabled plugin's id from
    -- _meta.lua; without it the plugin cannot be re-enabled there.
    name = "fleuron",
    fullname = _("Fleuron"),
    description = _("Adds printer's ornaments to books: headpieces, scene dividers and tailpieces."),
    version = "0.1.0",
}
