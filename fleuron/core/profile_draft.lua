-- The settings window's working copy of a profile: tabs change the draft, the book changes only on Apply.
-- Every ornament in the draft has an image, all sizes inside OrnamentLimits and, for the headpiece, a known
-- position, so the preview can draw it as it is. A broken or imageless ornament is left out, as the book does.
local BuiltinProfiles = require("fleuron/core/builtin_profiles")
local FrameLimits = require("fleuron/core/frame_limits")
local HeadpiecePosition = require("fleuron/core/headpiece_position")
local OrnamentCatalog = require("fleuron/core/ornament_catalog")
local OrnamentLimits = require("fleuron/core/ornament_limits")
local OrnamentRole = require("fleuron/core/ornament_role")
local ProfileResolver = require("fleuron/core/profile_resolver")

local ProfileDraft = {}
ProfileDraft.__index = ProfileDraft

local function readOrnament(role, ornament_settings)
    local ornament = OrnamentLimits.clampOrnament(ornament_settings)
    if not ornament or not OrnamentCatalog.findImagePath(ornament.ornament_id) then
        return nil
    end
    if role == OrnamentRole.HEADPIECE then
        ornament.position = HeadpiecePosition.resolve(ornament.position)
    else
        ornament.position = nil
    end
    return ornament
end

local function setOrnamentValue(draft, role, field_name, clamped_value)
    local ornament = draft.ornaments[role]
    if ornament and clamped_value ~= nil then
        ornament[field_name] = clamped_value
    end
end

local function readOrnaments(profile)
    local ornaments = {}
    local profile_settings = profile or {}
    for _index, role in ipairs(OrnamentRole.ALL) do
        ornaments[role] = readOrnament(role, profile_settings[role])
    end
    ornaments.frame = FrameLimits.clampFrame(profile_settings.frame)
    return ornaments
end

local function hasSameValuesAs(ornament, other_ornament)
    for field_name, value in pairs(ornament) do
        if other_ornament[field_name] ~= value then
            return false
        end
    end
    return true
end

local function areOrnamentsEqual(first_ornament, second_ornament)
    if first_ornament == nil or second_ornament == nil then
        return first_ornament == second_ornament
    end
    return hasSameValuesAs(first_ornament, second_ornament) and hasSameValuesAs(second_ornament, first_ornament)
end

-- profile nil means off (no ornaments).
function ProfileDraft.new(profile)
    local draft = setmetatable({}, ProfileDraft)
    draft:chooseProfile(profile)
    return draft
end

-- Starts over from the profile (nil for off), dropping every change.
function ProfileDraft:chooseProfile(profile)
    self.source_profile_id = ProfileResolver.findProfileId(profile)
    self.source_ornaments = readOrnaments(profile)
    self.ornaments = readOrnaments(profile)
end

-- The id of the profile the draft started from, or ProfileResolver.OFF_PROFILE_ID.
function ProfileDraft:getSourceProfileId()
    return self.source_profile_id
end

-- True when the ornaments differ from the profile the draft started from.
function ProfileDraft:isModified()
    for _index, role in ipairs(OrnamentRole.ALL) do
        if not areOrnamentsEqual(self.ornaments[role], self.source_ornaments[role]) then
            return true
        end
    end
    return false
end

-- The page frame counts as an ornament.
function ProfileDraft:hasOrnament()
    for _index, role in ipairs(OrnamentRole.ALL) do
        if self.ornaments[role] then
            return true
        end
    end
    return self.ornaments.frame ~= nil
end

-- { headpiece = ..., tailpiece = ..., frame = ... } as OrnamentPreview takes it; read it, never change it.
function ProfileDraft:getOrnamentSettings()
    return self.ornaments
end

-- A copy of the ornaments to save into a profile; later changes to the draft do not reach it.
function ProfileDraft:copyOrnaments()
    return readOrnaments(self.ornaments)
end

-- Puts the ornament into the role, keeping the role's sizes; an empty role gets the preset sizes.
-- The role's own ornament empties the role; an ornament without an image is ignored.
function ProfileDraft:toggleOrnament(role, ornament_id)
    local ornament = self.ornaments[role]
    if ornament and ornament.ornament_id == ornament_id then
        self.ornaments[role] = nil
        return
    end
    if not OrnamentCatalog.findImagePath(ornament_id) then
        return
    end
    ornament = ornament or BuiltinProfiles.buildDefaultOrnament(role, ornament_id)
    if ornament then
        ornament.ornament_id = ornament_id
        self.ornaments[role] = ornament
    end
end

-- The size setters keep the value inside OrnamentLimits; a role without an ornament is ignored.
function ProfileDraft:setHeight(role, height_in_em)
    setOrnamentValue(self, role, "height_in_em", OrnamentLimits.clampHeight(height_in_em))
end

function ProfileDraft:setSpaceAbove(role, space_in_em)
    setOrnamentValue(self, role, "space_above_in_em", OrnamentLimits.clampSpace(space_in_em))
end

function ProfileDraft:setSpaceBelow(role, space_in_em)
    setOrnamentValue(self, role, "space_below_in_em", OrnamentLimits.clampSpace(space_in_em))
end

function ProfileDraft:setHeadpiecePosition(position)
    setOrnamentValue(self, OrnamentRole.HEADPIECE, "position", HeadpiecePosition.resolve(position))
end

return ProfileDraft
