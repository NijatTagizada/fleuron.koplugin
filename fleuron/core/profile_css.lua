-- Turns a profile into ornament CSS for a book: looks up each ornament's image by id and hands the
-- styles to CssBuilder. An ornament whose image is unknown is left out, the rest of the profile still applies.
-- Sizes are kept inside OrnamentLimits.
local CssBuilder = require("fleuron/core/css_builder")
local NightOrnamentImage = require("fleuron/core/night_ornament_image")
local OrnamentCatalog = require("fleuron/core/ornament_catalog")
local OrnamentLimits = require("fleuron/core/ornament_limits")
local OrnamentRole = require("fleuron/core/ornament_role")

local ProfileCss = {}

-- The night image falls back to the normal one when it cannot be made.
local function findImageBase64(ornament_id, is_inverting_images)
    return is_inverting_images and NightOrnamentImage.findPngBase64(ornament_id)
        or OrnamentCatalog.findImageBase64(ornament_id)
end

local function buildOrnamentStyle(ornament_settings, is_inverting_images)
    local ornament_style = OrnamentLimits.clampOrnament(ornament_settings)
    if ornament_style then
        ornament_style.image_base64 = findImageBase64(ornament_style.ornament_id, is_inverting_images)
    end
    return ornament_style
end

-- True when the profile has ornaments at the chapters, not only a page frame or corners.
function ProfileCss.needsChapters(profile)
    for _index, role in ipairs(OrnamentRole.ALL) do
        if profile[role] then
            return true
        end
    end
    return false
end

-- is_inverting_images: the reader is in night mode with "Invert Images" on. Returns the CSS text, or "" when
-- nothing applies.
function ProfileCss.buildProfileCss(profile, chapters, is_inverting_images)
    return CssBuilder.buildCss({
        chapters = chapters,
        headpiece = buildOrnamentStyle(profile.headpiece, is_inverting_images),
        tailpiece = buildOrnamentStyle(profile.tailpiece, is_inverting_images),
    })
end

return ProfileCss
