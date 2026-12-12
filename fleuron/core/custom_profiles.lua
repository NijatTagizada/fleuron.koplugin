-- Saves the user's custom profiles: a new profile under a free id, or new ornaments for an existing one.
-- A new id comes from the current time, so a deleted profile's id is not given again and a book that still
-- remembers it falls back as for any deleted profile.
-- Built-in presets are never changed. Broken entries in the saved list are kept as they are.
local OrnamentRole = require("fleuron/core/ornament_role")
local ProfileCatalog = require("fleuron/core/profile_catalog")

local CustomProfiles = {}

local CUSTOM_PROFILE_ID_PREFIX = "custom_"

-- The custom profile table with this id as ProfileCatalog sees it, or nil (built-in, off or unknown).
local function findCustomProfile(custom_profiles, profile_id)
    local _ordered_profiles, profiles_by_id = ProfileCatalog.collectProfiles(custom_profiles)
    local profile = profiles_by_id[profile_id]
    for _index, custom_profile in ipairs(custom_profiles) do
        if custom_profile == profile then
            return custom_profile
        end
    end
    return nil
end

local function setOrnaments(profile, ornaments)
    for _index, role in ipairs(OrnamentRole.ALL) do
        profile[role] = ornaments[role]
    end
end

local function findFreeProfileId(custom_profiles)
    local _ordered_profiles, profiles_by_id = ProfileCatalog.collectProfiles(custom_profiles)
    local profile_number = os.time()
    while profiles_by_id[CUSTOM_PROFILE_ID_PREFIX .. profile_number] do
        profile_number = profile_number + 1
    end
    return CUSTOM_PROFILE_ID_PREFIX .. profile_number
end

-- ornaments: { headpiece = ..., tailpiece = ... }, either may be nil. Returns the new profile's id.
function CustomProfiles.saveNewProfile(settings_store, name, ornaments)
    local custom_profiles = settings_store:readCustomProfiles()
    local profile_id = findFreeProfileId(custom_profiles)
    local profile = { id = profile_id, name = name }
    setOrnaments(profile, ornaments)
    table.insert(custom_profiles, profile)
    settings_store:saveCustomProfiles(custom_profiles)
    return profile_id
end

-- Returns true when saved; an id that is not a custom profile is ignored.
function CustomProfiles.saveOrnaments(settings_store, profile_id, ornaments)
    local custom_profiles = settings_store:readCustomProfiles()
    local custom_profile = findCustomProfile(custom_profiles, profile_id)
    if not custom_profile then
        return false
    end
    setOrnaments(custom_profile, ornaments)
    settings_store:saveCustomProfiles(custom_profiles)
    return true
end

return CustomProfiles
