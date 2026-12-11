-- Where a headpiece sits relative to the chapter start; profiles store these values.
-- A missing position means ABOVE.
local HeadpiecePosition = {
    ABOVE = "above",
    BELOW = "below",
    BOTH = "both",
}

local function resolvePosition(position)
    return position or HeadpiecePosition.ABOVE
end

function HeadpiecePosition.isAbove(position)
    local resolved_position = resolvePosition(position)
    return resolved_position == HeadpiecePosition.ABOVE or resolved_position == HeadpiecePosition.BOTH
end

function HeadpiecePosition.isBelow(position)
    local resolved_position = resolvePosition(position)
    return resolved_position == HeadpiecePosition.BELOW or resolved_position == HeadpiecePosition.BOTH
end

return HeadpiecePosition
