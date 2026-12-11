-- Puts the built-in presets and the user's custom profiles into one list, in menu order
-- (built-ins first), plus a lookup by id. A custom profile cannot replace a built-in one with the same id,
-- and a custom profile without a text id and name (a broken settings file) is ignored.
local BuiltinProfiles = require("fleuron/builtin_profiles")
local ValueTypes = require("fleuron/value_types")
local _ = require("fleuron_i18n").gettext

local ProfileCatalog = {}

-- Returns ordered_profiles, profiles_by_id.
function ProfileCatalog.collectProfiles(custom_profiles)
    local ordered_profiles = {}
    local profiles_by_id = {}
    local function addProfile(profile)
        if ValueTypes.isTable(profile) and ValueTypes.isString(profile.id) and ValueTypes.isString(profile.name)
            and not profiles_by_id[profile.id] then
            profiles_by_id[profile.id] = profile
            table.insert(ordered_profiles, profile)
        end
    end
    for _index, profile in ipairs(BuiltinProfiles.PROFILES) do
        addProfile(profile)
    end
    for _index, profile in ipairs(ValueTypes.readTable(custom_profiles) or {}) do
        addProfile(profile)
    end
    return ordered_profiles, profiles_by_id
end

-- The profile's name, or "Off" for no profile.
function ProfileCatalog.findDisplayName(profile)
    if profile then
        return profile.name
    end
    return _("Off")
end

return ProfileCatalog
