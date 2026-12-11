-- Where a headpiece sits relative to the chapter start; profiles store these values.
-- A missing or unknown position (a broken settings file) means ABOVE.
local HeadpiecePosition = {
    ABOVE = "above",
    BELOW = "below",
    BOTH = "both",
}

function HeadpiecePosition.resolve(position)
    if position == HeadpiecePosition.BELOW or position == HeadpiecePosition.BOTH then
        return position
    end
    return HeadpiecePosition.ABOVE
end

function HeadpiecePosition.isAbove(position)
    local resolved_position = HeadpiecePosition.resolve(position)
    return resolved_position == HeadpiecePosition.ABOVE or resolved_position == HeadpiecePosition.BOTH
end

function HeadpiecePosition.isBelow(position)
    local resolved_position = HeadpiecePosition.resolve(position)
    return resolved_position == HeadpiecePosition.BELOW or resolved_position == HeadpiecePosition.BOTH
end

return HeadpiecePosition
