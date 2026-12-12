-- Puts the user's custom profiles and the built-in presets into one list, in menu order (custom ones first,
-- newest first), plus a lookup by id. A custom profile cannot replace a built-in one with the same id,
-- and a custom profile without a text id and name (a broken settings file) is ignored.
local BuiltinProfiles = require("fleuron/core/builtin_profiles")
local ValueTypes = require("fleuron/core/value_types")
local _ = require("fleuron_i18n").gettext

local ProfileCatalog = {}

-- Returns ordered_profiles, profiles_by_id.
function ProfileCatalog.collectProfiles(custom_profiles)
    local builtin_profiles = {}
    local valid_custom_profiles = {}
    local profiles_by_id = {}
    local function addProfile(profile, profile_list)
        if ValueTypes.isTable(profile) and ValueTypes.isString(profile.id) and ValueTypes.isString(profile.name)
            and not profiles_by_id[profile.id] then
            profiles_by_id[profile.id] = profile
            table.insert(profile_list, profile)
        end
    end
    -- Built-ins are looked at first so they win an id clash, but listed after the custom ones.
    for _index, profile in ipairs(BuiltinProfiles.PROFILES) do
        addProfile(profile, builtin_profiles)
    end
    for _index, profile in ipairs(ValueTypes.readTable(custom_profiles) or {}) do
        addProfile(profile, valid_custom_profiles)
    end
    local ordered_profiles = {}
    for index = #valid_custom_profiles, 1, -1 do
        table.insert(ordered_profiles, valid_custom_profiles[index])
    end
    for _index, profile in ipairs(builtin_profiles) do
        table.insert(ordered_profiles, profile)
    end
    return ordered_profiles, profiles_by_id
end

-- True for a profile from the user's list; false for a built-in preset or nil (off). A built-in id always means
-- the built-in preset, since built-ins win an id clash.
function ProfileCatalog.isCustomProfile(profile)
    if profile == nil then
        return false
    end
    for _index, builtin_profile in ipairs(BuiltinProfiles.PROFILES) do
        if builtin_profile.id == profile.id then
            return false
        end
    end
    return true
end

-- The profile's name, or "Off" for no profile.
function ProfileCatalog.findDisplayName(profile)
    if profile then
        return profile.name
    end
    return _("Off")
end

return ProfileCatalog
