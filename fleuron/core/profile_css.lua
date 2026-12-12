-- Turns a profile into ornament CSS for a book: looks up each ornament's image by id and hands the
-- styles to CssBuilder. An ornament whose image is unknown is left out, the rest of the profile still applies.
-- Sizes are kept inside OrnamentLimits.
local CssBuilder = require("fleuron/core/css_builder")
local OrnamentCatalog = require("fleuron/core/ornament_catalog")
local OrnamentLimits = require("fleuron/core/ornament_limits")

local ProfileCss = {}

local function buildOrnamentStyle(ornament_settings)
    local ornament_style = OrnamentLimits.clampOrnament(ornament_settings)
    if ornament_style then
        ornament_style.png_base64 = OrnamentCatalog.findPngBase64(ornament_style.ornament_id)
    end
    return ornament_style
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
