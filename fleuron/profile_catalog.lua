-- Puts the built-in presets and the user's custom profiles into one list, in menu order
-- (built-ins first), plus a lookup by id. A custom profile cannot replace a built-in one with the same id,
-- and a custom profile without an id is ignored.
local BuiltinProfiles = require("fleuron/builtin_profiles")

local ProfileCatalog = {}

-- Returns ordered_profiles, profiles_by_id.
function ProfileCatalog.collectProfiles(custom_profiles)
    local ordered_profiles = {}
    local profiles_by_id = {}
    local function addProfile(profile)
        if type(profile) == "table" and type(profile.id) == "string" and not profiles_by_id[profile.id] then
            profiles_by_id[profile.id] = profile
            table.insert(ordered_profiles, profile)
        end
    end
    for _index, profile in ipairs(BuiltinProfiles.PROFILES) do
        addProfile(profile)
    end
    if type(custom_profiles) == "table" then
        for _index, profile in ipairs(custom_profiles) do
            addProfile(profile)
        end
    end
    return ordered_profiles, profiles_by_id
end

return ProfileCatalog
