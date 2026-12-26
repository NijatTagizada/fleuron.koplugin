-- Allowed size of a page corner, in percent of the page's short side. Values are clamped and rounded to the step
-- wherever a profile is read. The space to the page's edge has the limits of a frame's margin.
-- Large corners may overlap: that is the user's choice.
local CornerCatalog = require("fleuron/core/corner_catalog")
local CornerLayout = require("fleuron/core/corner_layout")
local FrameLimits = require("fleuron/core/frame_limits")
local Limits = require("fleuron/core/limits")
local ValueTypes = require("fleuron/core/value_types")

local CornerLimits = {
    SIZE_STEP_PERCENT = 5,
}

local SIZE_MINIMUM_PERCENT = 10
local SIZE_MAXIMUM_PERCENT = 100
local SIZE_DEFAULT_PERCENT = 30

function CornerLimits.clampSize(size_percent)
    return Limits.clampOrDefault(size_percent, SIZE_MINIMUM_PERCENT, SIZE_MAXIMUM_PERCENT,
        CornerLimits.SIZE_STEP_PERCENT, SIZE_DEFAULT_PERCENT)
end

-- A copy of one corner's settings with every value inside the limits, or nil when there is no such corner image.
function CornerLimits.clampCorner(corner_settings)
    if not ValueTypes.isTable(corner_settings) or not CornerCatalog.findImagePath(corner_settings.corner_id) then
        return nil
    end
    return {
        corner_id = corner_settings.corner_id,
        size_percent = CornerLimits.clampSize(corner_settings.size_percent),
        is_flipped_horizontally = corner_settings.is_flipped_horizontally == true,
        is_flipped_vertically = corner_settings.is_flipped_vertically == true,
    }
end

-- A copy of a profile's corners (see CornerImages) with the broken ones left out, or nil when none is left.
function CornerLimits.clampCorners(corners_settings)
    if not ValueTypes.isTable(corners_settings) then
        return nil
    end
    local clamped_corners = {}
    for _index, position in ipairs(CornerLayout.POSITIONS) do
        clamped_corners[position.id] = CornerLimits.clampCorner(corners_settings[position.id])
    end
    if not next(clamped_corners) then
        return nil
    end
    clamped_corners.margin_percent = FrameLimits.clampMargin(corners_settings.margin_percent)
    return clamped_corners
end

return CornerLimits
