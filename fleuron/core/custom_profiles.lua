-- Saves the user's custom profiles: a new profile under a free id, new ornaments or a new name for an existing one,
-- or deletes one.
-- A new id comes from the current time, so a deleted profile's id is not given again and a book that still
-- remembers it falls back as for any deleted profile.
-- Built-in presets are never changed. Broken entries in the saved list are kept as they are.
local OrnamentRole = require("fleuron/core/ornament_role")
local ProfileCatalog = require("fleuron/core/profile_catalog")

local CustomProfiles = {}

local CUSTOM_PROFILE_ID_PREFIX = "custom_"

-- Position in the saved list of the custom profile with this id as ProfileCatalog sees it, or nil (built-in, off
-- or unknown).
local function findCustomProfileIndex(custom_profiles, profile_id)
    local _ordered_profiles, profiles_by_id = ProfileCatalog.collectProfiles(custom_profiles)
    local profile = profiles_by_id[profile_id]
    for index, custom_profile in ipairs(custom_profiles) do
        if custom_profile == profile then
            return index
        end
    end
    return nil
end

-- Runs changeProfiles(custom_profiles, index) on the saved list and saves it; returns false when the id is not a
-- custom profile.
local function changeCustomProfile(settings_store, profile_id, changeProfiles)
    local custom_profiles = settings_store:readCustomProfiles()
    local profile_index = findCustomProfileIndex(custom_profiles, profile_id)
    if not profile_index then
        return false
    end
    changeProfiles(custom_profiles, profile_index)
    settings_store:saveCustomProfiles(custom_profiles)
    return true
end

local function setOrnaments(profile, ornaments)
    for _index, role in ipairs(OrnamentRole.ALL) do
        profile[role] = ornaments[role]
    end
    profile.frame = ornaments.frame
    profile.corners = ornaments.corners
end

local function findFreeProfileId(custom_profiles)
    local _ordered_profiles, profiles_by_id = ProfileCatalog.collectProfiles(custom_profiles)
    local profile_number = os.time()
    while profiles_by_id[CUSTOM_PROFILE_ID_PREFIX .. profile_number] do
        profile_number = profile_number + 1
    end
    return CUSTOM_PROFILE_ID_PREFIX .. profile_number
end

-- ornaments: { headpiece = ..., tailpiece = ..., frame = ..., corners = ... }, each may be nil.
-- Returns the new profile's id.
function CustomProfiles.saveNewProfile(settings_store, name, ornaments)
    local custom_profiles = settings_store:readCustomProfiles()
    local profile_id = findFreeProfileId(custom_profiles)
    local profile = { id = profile_id, name = name }
    setOrnaments(profile, ornaments)
    table.insert(custom_profiles, profile)
    settings_store:saveCustomProfiles(custom_profiles)
    return profile_id
end

-- saveOrnaments, renameProfile and deleteProfile return true when saved and ignore an id that is not a custom profile.
function CustomProfiles.saveOrnaments(settings_store, profile_id, ornaments)
    return changeCustomProfile(settings_store, profile_id, function(custom_profiles, profile_index)
        setOrnaments(custom_profiles[profile_index], ornaments)
    end)
end

function CustomProfiles.renameProfile(settings_store, profile_id, name)
    return changeCustomProfile(settings_store, profile_id, function(custom_profiles, profile_index)
        custom_profiles[profile_index].name = name
    end)
end

function CustomProfiles.deleteProfile(settings_store, profile_id)
    return changeCustomProfile(settings_store, profile_id, function(custom_profiles, profile_index)
        table.remove(custom_profiles, profile_index)
    end)
end

return CustomProfiles
