-- Built-in presets shipped with the plugin. Users cannot change or delete them.
-- Custom profiles have the same fields and may have a page frame (see FrameLimits) or page corners (see
-- CornerLimits). Any of them may be missing.
local HeadpiecePosition = require("fleuron/core/headpiece_position")
local OrnamentRole = require("fleuron/core/ornament_role")
local _ = require("fleuron_i18n").gettext

local BuiltinProfiles = {}

local function buildHeadpiece(ornament_id)
    return {
        ornament_id = ornament_id,
        height_in_em = 3,
        space_above_in_em = 0,
        space_below_in_em = 0.75,
        position = HeadpiecePosition.ABOVE,
    }
end

local function buildTailpiece(ornament_id)
    return {
        ornament_id = ornament_id,
        height_in_em = 2.25,
        space_above_in_em = 1,
        space_below_in_em = 0,
    }
end

local ORNAMENT_BUILDERS_BY_ROLE = {
    [OrnamentRole.HEADPIECE] = buildHeadpiece,
    [OrnamentRole.TAILPIECE] = buildTailpiece,
}

-- The preset size and place for an ornament put into an empty role, or nil for an unknown role.
function BuiltinProfiles.buildDefaultOrnament(role, ornament_id)
    local buildOrnament = ORNAMENT_BUILDERS_BY_ROLE[role]
    if not buildOrnament then
        return nil
    end
    return buildOrnament(ornament_id)
end

BuiltinProfiles.PROFILES = {
    { id = "classic",          name = _("Classic"), headpiece = buildHeadpiece("vd_36"), tailpiece = buildTailpiece("vd_47") },
    { id = "antique",          name = _("Antique"), headpiece = buildHeadpiece("vv_23"), tailpiece = buildTailpiece("vo_43") },
    { id = "modern",           name = _("Modern"),  headpiece = buildHeadpiece("vo_06"), tailpiece = buildTailpiece("vo_58") },
    { id = "poetry",           name = _("Poetry"),  headpiece = buildHeadpiece("vd_47"), tailpiece = buildTailpiece("vo_51") },
    { id = "fantasy",          name = _("Fantasy"), headpiece = buildHeadpiece("vo_37"), tailpiece = buildTailpiece("vo_38") },
}

return BuiltinProfiles
