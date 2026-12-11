-- Where a headpiece sits relative to the chapter start; profiles store these values.
-- A missing or unknown position (a broken settings file) means ABOVE.
local HeadpiecePosition = {
    ABOVE = "above",
    BELOW = "below",
    BOTH = "both",
}

local function resolvePosition(position)
    if position == HeadpiecePosition.BELOW or position == HeadpiecePosition.BOTH then
        return position
    end
    return HeadpiecePosition.ABOVE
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
