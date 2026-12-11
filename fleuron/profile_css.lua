-- Turns a profile into ornament CSS for a book: looks up each ornament's image by id and hands the
-- styles to CssBuilder. An ornament whose image is unknown is left out, the rest of the profile still applies.
-- Sizes are kept inside OrnamentLimits.
local CssBuilder = require("fleuron/css_builder")
local OrnamentCatalog = require("fleuron/ornament_catalog")
local OrnamentLimits = require("fleuron/ornament_limits")
local ValueTypes = require("fleuron/value_types")

local ProfileCss = {}

local function buildOrnamentStyle(ornament_settings)
    if not ValueTypes.isTable(ornament_settings) then
        return nil
    end
    return {
        png_base64 = OrnamentCatalog.findPngBase64(ornament_settings.ornament_id),
        height_in_em = OrnamentLimits.clampHeight(ornament_settings.height_in_em),
        space_above_in_em = OrnamentLimits.clampSpace(ornament_settings.space_above_in_em),
        space_below_in_em = OrnamentLimits.clampSpace(ornament_settings.space_below_in_em),
        position = ornament_settings.position,
    }
end

-- Returns the CSS text, or "" when nothing applies.
function ProfileCss.buildProfileCss(profile, chapters)
    return CssBuilder.buildCss({
        chapters = chapters,
        headpiece = buildOrnamentStyle(profile.headpiece),
        tailpiece = buildOrnamentStyle(profile.tailpiece),
    })
end

return ProfileCss
