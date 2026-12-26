-- Keeps numbers from settings files and controls inside a range.
local ValueTypes = require("fleuron/core/value_types")

local Limits = {}

-- The value rounded to the nearest step and moved inside the range.
function Limits.clampToStep(value, minimum, maximum, step)
    local rounded_value = math.floor(value / step + 0.5) * step
    return math.max(minimum, math.min(maximum, rounded_value))
end

-- As clampToStep, but a value that is not a number gives the default.
function Limits.clampOrDefault(value, minimum, maximum, step, default)
    if not ValueTypes.isNumber(value) then
        return default
    end
    return Limits.clampToStep(value, minimum, maximum, step)
end

return Limits
