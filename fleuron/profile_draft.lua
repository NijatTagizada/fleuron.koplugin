-- The settings window's working copy of a profile: tabs change the draft, the book changes only on Apply.
-- Every ornament in the draft has an image, all sizes inside OrnamentLimits and, for the headpiece, a known
-- position, so the preview can draw it as it is. A broken or imageless ornament is left out, as the book does.
local BuiltinProfiles = require("fleuron/builtin_profiles")
local HeadpiecePosition = require("fleuron/headpiece_position")
local OrnamentCatalog = require("fleuron/ornament_catalog")
local OrnamentLimits = require("fleuron/ornament_limits")
local OrnamentRole = require("fleuron/ornament_role")
local ProfileResolver = require("fleuron/profile_resolver")
local ValueTypes = require("fleuron/value_types")

local ProfileDraft = {}
ProfileDraft.__index = ProfileDraft

local function readOrnament(role, ornament_settings)
    local ornament = OrnamentLimits.clampOrnament(ornament_settings)
    if not ornament or not OrnamentCatalog.findPngPath(ornament.ornament_id) then
        return nil
    end
    if role == OrnamentRole.HEADPIECE then
        ornament.position = HeadpiecePosition.resolve(ornament.position)
    else
        ornament.position = nil
    end
    return ornament
end

local function readOrnaments(profile)
    local ornaments = {}
    local profile_settings = ValueTypes.readTable(profile) or {}
    for _index, role in ipairs(OrnamentRole.ALL) do
        ornaments[role] = readOrnament(role, profile_settings[role])
    end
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
    self.source_profile_id = ValueTypes.isTable(profile) and profile.id or ProfileResolver.OFF_PROFILE_ID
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

-- { headpiece = ..., tailpiece = ... } as OrnamentPreview takes it; read it, never change it.
function ProfileDraft:getOrnamentSettings()
    return self.ornaments
end

-- Puts the ornament into the role, keeping the role's sizes; an empty role gets the preset sizes.
-- An ornament without an image is ignored.
function ProfileDraft:chooseOrnament(role, ornament_id)
    if not OrnamentCatalog.findPngPath(ornament_id) then
        return
    end
    local ornament = self.ornaments[role] or BuiltinProfiles.buildDefaultOrnament(role, ornament_id)
    if not ornament then
        return
    end
    ornament.ornament_id = ornament_id
    self.ornaments[role] = readOrnament(role, ornament)
end

function ProfileDraft:setOrnamentValue(role, field_name, clamped_value)
    local ornament = self.ornaments[role]
    if ornament and clamped_value ~= nil then
        ornament[field_name] = clamped_value
    end
end

-- The size setters keep the value inside OrnamentLimits; a role without an ornament is ignored.
function ProfileDraft:setHeight(role, height_in_em)
    self:setOrnamentValue(role, "height_in_em", OrnamentLimits.clampHeight(height_in_em))
end

function ProfileDraft:setSpaceAbove(role, space_in_em)
    self:setOrnamentValue(role, "space_above_in_em", OrnamentLimits.clampSpace(space_in_em))
end

function ProfileDraft:setSpaceBelow(role, space_in_em)
    self:setOrnamentValue(role, "space_below_in_em", OrnamentLimits.clampSpace(space_in_em))
end

function ProfileDraft:setHeadpiecePosition(position)
    self:setOrnamentValue(OrnamentRole.HEADPIECE, "position", HeadpiecePosition.resolve(position))
end

return ProfileDraft
