-- Type checks for values that come from settings files or KOReader and may be missing or broken.
local ValueTypes = {}

function ValueTypes.isTable(value)
    return type(value) == "table"
end

function ValueTypes.isString(value)
    return type(value) == "string"
end

function ValueTypes.isNonEmptyString(value)
    return ValueTypes.isString(value) and value ~= ""
end

function ValueTypes.isNumber(value)
    return type(value) == "number"
end

-- The value when it is a table, otherwise nil.
function ValueTypes.readTable(value)
    if ValueTypes.isTable(value) then
        return value
    end
    return nil
end

return ValueTypes
