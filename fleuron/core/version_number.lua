-- Compares release version numbers like "1.2.0" or "v1.10.3", part by part; a missing part counts as 0.
local VersionNumber = {}

-- The version without a leading "v" (release tags are written "v1.2.0").
function VersionNumber.readTag(tag)
    return (tostring(tag):gsub("^v", ""))
end

-- The version as shown to the user, e.g. "v1.2.0".
function VersionNumber.formatLabel(version)
    return "v" .. version
end

local function readParts(version)
    local parts = {}
    for part in VersionNumber.readTag(version):gmatch("[^.]+") do
        table.insert(parts, tonumber(part) or 0)
    end
    return parts
end

function VersionNumber.isNewer(candidate_version, installed_version)
    local candidate_parts, installed_parts = readParts(candidate_version), readParts(installed_version)
    for index = 1, math.max(#candidate_parts, #installed_parts) do
        local candidate_part, installed_part = candidate_parts[index] or 0, installed_parts[index] or 0
        if candidate_part ~= installed_part then
            return candidate_part > installed_part
        end
    end
    return false
end

return VersionNumber
