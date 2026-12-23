-- Allowed size and margins of a page frame, in percent. Values are clamped and rounded to the step wherever a profile
-- is read, so even a broken settings file cannot produce a frame whose corners overlap.
local FrameCatalog = require("fleuron/core/frame_catalog")
local Limits = require("fleuron/core/limits")
local ValueTypes = require("fleuron/core/value_types")

local FrameLimits = {
    SIZE_STEP_PERCENT = 5,
    MARGIN_STEP_PERCENT = 1,
}

local SIZE_MINIMUM_PERCENT = 50
local SIZE_MAXIMUM_PERCENT = 150
local SIZE_DEFAULT_PERCENT = 60
local MARGIN_MINIMUM_PERCENT = 0
local MARGIN_MAXIMUM_PERCENT = 10

local function clampPercent(percent, minimum, maximum, step, default)
    if not ValueTypes.isNumber(percent) then
        return default
    end
    return Limits.clampToStep(percent, minimum, maximum, step)
end

function FrameLimits.clampSize(size_percent)
    return clampPercent(size_percent, SIZE_MINIMUM_PERCENT, SIZE_MAXIMUM_PERCENT, FrameLimits.SIZE_STEP_PERCENT,
        SIZE_DEFAULT_PERCENT)
end

function FrameLimits.clampMargin(margin_percent)
    return clampPercent(margin_percent, MARGIN_MINIMUM_PERCENT, MARGIN_MAXIMUM_PERCENT, FrameLimits.MARGIN_STEP_PERCENT,
        MARGIN_MINIMUM_PERCENT)
end

-- A copy of a profile's frame settings with every value inside the limits, or nil when there is no such frame.
function FrameLimits.clampFrame(frame_settings)
    if not ValueTypes.isTable(frame_settings) or not FrameCatalog.findFrame(frame_settings.frame_id) then
        return nil
    end
    local margin_percents = ValueTypes.readTable(frame_settings.margin_percents) or {}
    return {
        frame_id = frame_settings.frame_id,
        size_percent = FrameLimits.clampSize(frame_settings.size_percent),
        margin_percents = {
            left = FrameLimits.clampMargin(margin_percents.left),
            top = FrameLimits.clampMargin(margin_percents.top),
            right = FrameLimits.clampMargin(margin_percents.right),
            bottom = FrameLimits.clampMargin(margin_percents.bottom),
        },
    }
end

return FrameLimits
