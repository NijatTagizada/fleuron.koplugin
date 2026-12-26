-- The working copy of a profile in a ProfileWindow: tabs change the draft, the book changes only on Apply.
-- Every ornament in the draft has an image, all sizes inside OrnamentLimits and, for the headpiece, a known
-- position, so the preview can draw it as it is. A broken or imageless ornament is left out, as the book does.
-- The page frame is kept inside FrameLimits and the page corners inside CornerLimits the same way. A page has a frame
-- or corners: choosing one takes the other off, and taking it off again brings back what the profile had.
local BuiltinProfiles = require("fleuron/core/builtin_profiles")
local CornerLimits = require("fleuron/core/corner_limits")
local FrameLimits = require("fleuron/core/frame_limits")
local HeadpiecePosition = require("fleuron/core/headpiece_position")
local OrnamentCatalog = require("fleuron/core/ornament_catalog")
local OrnamentLimits = require("fleuron/core/ornament_limits")
local OrnamentRole = require("fleuron/core/ornament_role")
local ProfileResolver = require("fleuron/core/profile_resolver")
local ValueTypes = require("fleuron/core/value_types")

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
    ornaments.corners = CornerLimits.clampCorners(profile_settings.corners)
    return ornaments
end

local areSettingsEqual

local function hasSameValuesAs(settings, other_settings)
    for field_name, value in pairs(settings) do
        if not areSettingsEqual(value, other_settings[field_name]) then
            return false
        end
    end
    return true
end

-- Compares tables by their values, also the tables in them (a frame's margins).
function areSettingsEqual(first_settings, second_settings)
    if not ValueTypes.isTable(first_settings) or not ValueTypes.isTable(second_settings) then
        return first_settings == second_settings
    end
    return hasSameValuesAs(first_settings, second_settings) and hasSameValuesAs(second_settings, first_settings)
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
    return not areSettingsEqual(self.ornaments, self.source_ornaments)
end

-- The page frame and corners count as ornaments.
function ProfileDraft:hasOrnament()
    for _index, role in ipairs(OrnamentRole.ALL) do
        if self.ornaments[role] then
            return true
        end
    end
    return self.ornaments.frame ~= nil or self.ornaments.corners ~= nil
end

-- { headpiece = ..., tailpiece = ..., frame = ..., corners = ... } as OrnamentPreview takes it; read it,
-- never change it.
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

-- Chooses the page frame, keeping the size and margins; a first frame gets the default ones. The chosen frame's own
-- id takes the frame off.
function ProfileDraft:toggleFrame(frame_id)
    local frame = self.ornaments.frame
    if frame and frame.frame_id == frame_id then
        self.ornaments.frame = nil
        self.ornaments.corners = CornerLimits.clampCorners(self.source_ornaments.corners)
    elseif frame then
        frame.frame_id = frame_id
    else
        self.ornaments.frame = FrameLimits.clampFrame({ frame_id = frame_id })
        self.ornaments.corners = nil
    end
end

-- The frame setters keep the value inside FrameLimits; without a frame they do nothing.
function ProfileDraft:setFrameSize(size_percent)
    local frame = self.ornaments.frame
    if frame then
        frame.size_percent = FrameLimits.clampSize(size_percent)
    end
end

-- side: left, top, right or bottom.
function ProfileDraft:setFrameMargin(side, margin_percent)
    local frame = self.ornaments.frame
    if frame then
        frame.margin_percents[side] = FrameLimits.clampMargin(margin_percent)
    end
end

-- Puts the image into the corner, keeping its size, margins and flips; an empty corner gets the default ones. The
-- corner's own image empties it. position_id: an id of CornerLayout.POSITIONS.
function ProfileDraft:toggleCorner(position_id, corner_id)
    local corners = self.ornaments.corners or {}
    local corner = corners[position_id]
    if corner and corner.corner_id == corner_id then
        corners[position_id] = nil
    elseif corner then
        corner.corner_id = corner_id
    else
        corners[position_id] = { corner_id = corner_id }
    end
    self.ornaments.corners = CornerLimits.clampCorners(corners)
    if self.ornaments.corners then
        self.ornaments.frame = nil
    else
        self.ornaments.frame = FrameLimits.clampFrame(self.source_ornaments.frame)
    end
end

local function setCornerValue(draft, position_id, field_name, value)
    local corners = draft.ornaments.corners
    if corners and corners[position_id] then
        corners[position_id][field_name] = value
    end
end

-- The corner setters do nothing for an empty corner.
function ProfileDraft:setCornerSize(position_id, size_percent)
    setCornerValue(self, position_id, "size_percent", CornerLimits.clampSize(size_percent))
end

-- The space to the page's left or right edge, whichever the corner touches.
function ProfileDraft:setCornerHorizontalMargin(position_id, margin_percent)
    setCornerValue(self, position_id, "horizontal_margin_percent", FrameLimits.clampMargin(margin_percent))
end

-- The space to the page's top or bottom edge, whichever the corner touches.
function ProfileDraft:setCornerVerticalMargin(position_id, margin_percent)
    setCornerValue(self, position_id, "vertical_margin_percent", FrameLimits.clampMargin(margin_percent))
end

function ProfileDraft:setCornerFlippedHorizontally(position_id, is_flipped)
    setCornerValue(self, position_id, "is_flipped_horizontally", is_flipped)
end

function ProfileDraft:setCornerFlippedVertically(position_id, is_flipped)
    setCornerValue(self, position_id, "is_flipped_vertically", is_flipped)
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
