-- Keeps numbers from settings files and controls inside a range.
local Limits = {}

-- The value rounded to the nearest step and moved inside the range.
function Limits.clampToStep(value, minimum, maximum, step)
    local rounded_value = math.floor(value / step + 0.5) * step
    return math.max(minimum, math.min(maximum, rounded_value))
end

return Limits
