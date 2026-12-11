-- Allowed ornament height and spacing, in em. Values are clamped and rounded to the step wherever a profile
-- is read, so even a broken settings file cannot produce a blurry or page-sized ornament.
local ValueTypes = require("fleuron/value_types")

local OrnamentLimits = {
    HEIGHT_MINIMUM_IN_EM = 1,
    HEIGHT_MAXIMUM_IN_EM = 6,
    SPACE_MINIMUM_IN_EM = 0,
    SPACE_MAXIMUM_IN_EM = 4,
    STEP_IN_EM = 0.25,
}

local function clampToStep(value, minimum, maximum)
    local rounded_value = math.floor(value / OrnamentLimits.STEP_IN_EM + 0.5) * OrnamentLimits.STEP_IN_EM
    return math.max(minimum, math.min(maximum, rounded_value))
end

-- The height inside the limits, or nil when it is missing (the ornament is then left out).
function OrnamentLimits.clampHeight(height_in_em)
    if not ValueTypes.isNumber(height_in_em) then
        return nil
    end
    return clampToStep(height_in_em, OrnamentLimits.HEIGHT_MINIMUM_IN_EM, OrnamentLimits.HEIGHT_MAXIMUM_IN_EM)
end

-- The space inside the limits; a missing space is no space.
function OrnamentLimits.clampSpace(space_in_em)
    if not ValueTypes.isNumber(space_in_em) then
        return OrnamentLimits.SPACE_MINIMUM_IN_EM
    end
    return clampToStep(space_in_em, OrnamentLimits.SPACE_MINIMUM_IN_EM, OrnamentLimits.SPACE_MAXIMUM_IN_EM)
end

return OrnamentLimits
