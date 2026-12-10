-- Built-in presets shipped with the plugin. Users cannot delete them, so DEFAULT_PROFILE_ID is always
-- available as the last fallback when a chosen profile has been deleted.
--
-- Profile shape (custom profiles use the same shape):
--   { id, name,
--     headpiece = { ornament_id, height_in_em, space_above_in_em, space_below_in_em, position = "above"|"below"|"both" },
--     tailpiece = { ornament_id, height_in_em, space_above_in_em, space_below_in_em } }
-- Either ornament may be missing; ornament ids refer to OrnamentCatalog.
local _ = require("fleuron_i18n").gettext

local BuiltinProfiles = {}

BuiltinProfiles.DEFAULT_PROFILE_ID = "classic"

BuiltinProfiles.PROFILES = {
    {
        id = "classic",
        name = _("Classic"),
        headpiece = {
            ornament_id = "test_headpiece", height_in_em = 3,
            space_above_in_em = 0, space_below_in_em = 0.8, position = "above",
        },
        tailpiece = {
            ornament_id = "test_tailpiece", height_in_em = 2.2,
            space_above_in_em = 1, space_below_in_em = 0,
        },
    },
}

return BuiltinProfiles
