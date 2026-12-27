-- Usage: cd into the plugin dir, then `lua tests/_test_profile_draft.lua`.
local HeadpiecePosition = require("fleuron/core/headpiece_position")
local OrnamentLimits = require("fleuron/core/ornament_limits")
local OrnamentRole = require("fleuron/core/ornament_role")
local OFF_PROFILE_ID = require("fleuron/core/profile_resolver").OFF_PROFILE_ID
local HEADPIECE, TAILPIECE = OrnamentRole.HEADPIECE, OrnamentRole.TAILPIECE
local HEADPIECE_ID, TAILPIECE_ID, OTHER_ORNAMENT_ID = "head", "tail", "other"
local MISSING_ORNAMENT_ID = "missing"
local UNKNOWN_POSITION = "middle"
local PROFILE_ID = "mine"
local KNOWN_ORNAMENT_IDS = { [HEADPIECE_ID] = true, [TAILPIECE_ID] = true, [OTHER_ORNAMENT_ID] = true }
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["fleuron/core/custom_ornament_folder"] = {
    CORNERS = { findImagePath = function() return nil end },
}
package.loaded["fleuron/core/ornament_catalog"] = {
    findImagePath = function(ornament_id)
        if KNOWN_ORNAMENT_IDS[ornament_id] then
            return "ornaments/" .. ornament_id .. ".png"
        end
        return nil
    end,
}
local BuiltinProfiles = dofile("fleuron/core/builtin_profiles.lua")
package.loaded["fleuron/core/builtin_profiles"] = BuiltinProfiles
local ProfileDraft = dofile("fleuron/core/profile_draft.lua")

local passed_count, failed_count = 0, 0
local function runTest(test_name, test_body)
    local succeeded, error_message = pcall(test_body)
    if succeeded then
        passed_count = passed_count + 1
    else
        failed_count = failed_count + 1
        io.stderr:write("FAIL  " .. test_name .. "\n  " .. tostring(error_message) .. "\n")
    end
end
local function assertEqual(actual_value, expected_value, context)
    if actual_value ~= expected_value then
        error((context or "")
            .. " expected=" .. string.format("%q", tostring(expected_value))
            .. " got=" .. string.format("%q", tostring(actual_value)), 2)
    end
end

local function buildProfile()
    return {
        id = PROFILE_ID,
        name = "Mine",
        headpiece = { ornament_id = HEADPIECE_ID, height_in_em = 3, space_above_in_em = 0, space_below_in_em = 0.75, position = HeadpiecePosition.BOTH },
        tailpiece = { ornament_id = TAILPIECE_ID, height_in_em = 2, space_above_in_em = 1, space_below_in_em = 0 },
    }
end

runTest("draft copies the profile without sharing its tables", function()
    local profile = buildProfile()
    local draft = ProfileDraft.new(profile)
    local headpiece = draft:getOrnamentSettings()[HEADPIECE]
    assertEqual(draft:getSourceProfileId(), PROFILE_ID)
    assertEqual(headpiece.ornament_id, HEADPIECE_ID)
    assertEqual(headpiece.position, HeadpiecePosition.BOTH)
    assertEqual(draft:getOrnamentSettings()[TAILPIECE].height_in_em, 2)
    assertEqual(draft:isModified(), false)
    draft:setHeight(HEADPIECE, 4)
    assertEqual(profile.headpiece.height_in_em, 3, "profile untouched")
end)

runTest("no profile is off: no ornaments", function()
    local draft = ProfileDraft.new(nil)
    assertEqual(draft:getSourceProfileId(), OFF_PROFILE_ID)
    assertEqual(draft:getOrnamentSettings()[HEADPIECE], nil)
    assertEqual(draft:getOrnamentSettings()[TAILPIECE], nil)
end)

runTest("broken values are completed and clamped so the preview can draw them", function()
    local draft = ProfileDraft.new({
        id = "broken",
        headpiece = { ornament_id = HEADPIECE_ID, height_in_em = 40, space_above_in_em = "x", position = UNKNOWN_POSITION },
        tailpiece = { ornament_id = TAILPIECE_ID, height_in_em = 2, position = HeadpiecePosition.BELOW },
    })
    local headpiece = draft:getOrnamentSettings()[HEADPIECE]
    assertEqual(headpiece.height_in_em, OrnamentLimits.HEIGHT_MAXIMUM_IN_EM)
    assertEqual(headpiece.space_above_in_em, OrnamentLimits.SPACE_MINIMUM_IN_EM)
    assertEqual(headpiece.space_below_in_em, OrnamentLimits.SPACE_MINIMUM_IN_EM)
    assertEqual(headpiece.position, HeadpiecePosition.ABOVE)
    assertEqual(draft:getOrnamentSettings()[TAILPIECE].position, nil, "tailpiece has no position")
end)

runTest("ornament without height or image is left out", function()
    local draft = ProfileDraft.new({
        id = "partial",
        headpiece = { ornament_id = HEADPIECE_ID },
        tailpiece = { ornament_id = MISSING_ORNAMENT_ID, height_in_em = 2 },
    })
    assertEqual(draft:getOrnamentSettings()[HEADPIECE], nil)
    assertEqual(draft:getOrnamentSettings()[TAILPIECE], nil)
end)

runTest("size changes stay inside the limits and mark the draft modified", function()
    local draft = ProfileDraft.new(buildProfile())
    draft:setHeight(HEADPIECE, 0.1)
    draft:setSpaceAbove(TAILPIECE, 2.6)
    draft:setSpaceBelow(TAILPIECE, 99)
    assertEqual(draft:getOrnamentSettings()[HEADPIECE].height_in_em, OrnamentLimits.HEIGHT_MINIMUM_IN_EM)
    assertEqual(draft:getOrnamentSettings()[TAILPIECE].space_above_in_em, 2.5)
    assertEqual(draft:getOrnamentSettings()[TAILPIECE].space_below_in_em, OrnamentLimits.SPACE_MAXIMUM_IN_EM)
    assertEqual(draft:isModified(), true)
end)

runTest("a missing height keeps the old one", function()
    local draft = ProfileDraft.new(buildProfile())
    draft:setHeight(HEADPIECE, nil)
    assertEqual(draft:getOrnamentSettings()[HEADPIECE].height_in_em, 3)
    assertEqual(draft:isModified(), false)
end)

runTest("changing a value back is not a modification", function()
    local draft = ProfileDraft.new(buildProfile())
    draft:setHeight(HEADPIECE, 4)
    draft:setHeight(HEADPIECE, 3)
    assertEqual(draft:isModified(), false)
end)

runTest("headpiece position is checked; unknown means above", function()
    local draft = ProfileDraft.new(buildProfile())
    draft:setHeadpiecePosition(HeadpiecePosition.BELOW)
    assertEqual(draft:getOrnamentSettings()[HEADPIECE].position, HeadpiecePosition.BELOW)
    draft:setHeadpiecePosition(UNKNOWN_POSITION)
    assertEqual(draft:getOrnamentSettings()[HEADPIECE].position, HeadpiecePosition.ABOVE)
end)

runTest("changes to an empty role are ignored", function()
    local draft = ProfileDraft.new(nil)
    draft:setHeight(HEADPIECE, 3)
    draft:setHeadpiecePosition(HeadpiecePosition.BOTH)
    assertEqual(draft:getOrnamentSettings()[HEADPIECE], nil)
    assertEqual(draft:isModified(), false)
end)

runTest("choosing an ornament keeps the role's sizes", function()
    local draft = ProfileDraft.new(buildProfile())
    draft:toggleOrnament(HEADPIECE, OTHER_ORNAMENT_ID)
    local headpiece = draft:getOrnamentSettings()[HEADPIECE]
    assertEqual(headpiece.ornament_id, OTHER_ORNAMENT_ID)
    assertEqual(headpiece.height_in_em, 3)
    assertEqual(headpiece.position, HeadpiecePosition.BOTH)
    assertEqual(draft:isModified(), true)
end)

runTest("choosing an ornament for an empty role uses the preset sizes", function()
    local draft = ProfileDraft.new(nil)
    draft:toggleOrnament(TAILPIECE, TAILPIECE_ID)
    local tailpiece = draft:getOrnamentSettings()[TAILPIECE]
    local preset_tailpiece = BuiltinProfiles.buildDefaultOrnament(TAILPIECE, TAILPIECE_ID)
    assertEqual(tailpiece.ornament_id, TAILPIECE_ID)
    assertEqual(tailpiece.height_in_em, preset_tailpiece.height_in_em)
    assertEqual(tailpiece.space_above_in_em, preset_tailpiece.space_above_in_em)
    assertEqual(draft:getSourceProfileId(), OFF_PROFILE_ID)
    assertEqual(draft:isModified(), true)
end)

runTest("choosing the role's own ornament empties the role", function()
    local draft = ProfileDraft.new(buildProfile())
    draft:toggleOrnament(HEADPIECE, HEADPIECE_ID)
    assertEqual(draft:getOrnamentSettings()[HEADPIECE], nil)
    assertEqual(draft:getOrnamentSettings()[TAILPIECE].ornament_id, TAILPIECE_ID)
    assertEqual(draft:isModified(), true)
    assertEqual(draft:copyOrnaments()[HEADPIECE], nil)
end)

runTest("an emptied role chosen again gets the preset sizes", function()
    local draft = ProfileDraft.new(buildProfile())
    draft:toggleOrnament(HEADPIECE, HEADPIECE_ID)
    draft:toggleOrnament(HEADPIECE, HEADPIECE_ID)
    local headpiece = draft:getOrnamentSettings()[HEADPIECE]
    assertEqual(headpiece.ornament_id, HEADPIECE_ID)
    assertEqual(headpiece.position, BuiltinProfiles.buildDefaultOrnament(HEADPIECE, HEADPIECE_ID).position)
end)

runTest("an ornament without an image or an unknown role is ignored", function()
    local draft = ProfileDraft.new(buildProfile())
    draft:toggleOrnament(HEADPIECE, MISSING_ORNAMENT_ID)
    draft:toggleOrnament("divider", OTHER_ORNAMENT_ID)
    assertEqual(draft:getOrnamentSettings()[HEADPIECE].ornament_id, HEADPIECE_ID)
    assertEqual(draft:getOrnamentSettings().divider, nil)
    assertEqual(draft:isModified(), false)
end)

runTest("choosing another profile drops every change", function()
    local draft = ProfileDraft.new(buildProfile())
    draft:setHeight(HEADPIECE, 5)
    draft:chooseProfile(BuiltinProfiles.PROFILES[1])
    assertEqual(draft:getSourceProfileId(), BuiltinProfiles.PROFILES[1].id)
    assertEqual(draft:isModified(), false)
    draft:chooseProfile(nil)
    assertEqual(draft:getSourceProfileId(), OFF_PROFILE_ID)
end)

runTest("copied ornaments keep the changes and do not follow later ones", function()
    local draft = ProfileDraft.new(buildProfile())
    draft:setHeight(HEADPIECE, 5)
    local ornaments = draft:copyOrnaments()
    draft:setHeight(HEADPIECE, 4)
    assertEqual(ornaments[HEADPIECE].height_in_em, 5)
    assertEqual(ornaments[HEADPIECE].position, HeadpiecePosition.BOTH)
    assertEqual(ornaments[TAILPIECE].ornament_id, TAILPIECE_ID)
end)

runTest("copy of an off draft has no ornaments", function()
    local ornaments = ProfileDraft.new(nil):copyOrnaments()
    assertEqual(ornaments[HEADPIECE], nil)
    assertEqual(ornaments[TAILPIECE], nil)
end)

runTest("a draft has an ornament while one role still has one", function()
    local draft = ProfileDraft.new(buildProfile())
    draft:toggleOrnament(HEADPIECE, HEADPIECE_ID)
    assertEqual(draft:hasOrnament(), true)
    draft:toggleOrnament(TAILPIECE, TAILPIECE_ID)
    assertEqual(draft:hasOrnament(), false)
end)

runTest("an off draft has no ornament", function()
    assertEqual(ProfileDraft.new(nil):hasOrnament(), false)
end)

runTest("the page frame is kept, copied for saving and counts as an ornament", function()
    local profile = { id = PROFILE_ID, name = "Framed", frame = { frame_id = "rf_19", size_percent = 80 } }
    local draft = ProfileDraft.new(profile)
    assertEqual(draft:hasOrnament(), true)
    assertEqual(draft:isModified(), false)
    local copied_frame = draft:copyOrnaments().frame
    assertEqual(copied_frame.frame_id, "rf_19")
    assertEqual(copied_frame.size_percent, 80)
    assertEqual(copied_frame ~= profile.frame, true, "own table:")
    draft:chooseProfile(nil)
    assertEqual(draft:hasOrnament(), false)
end)

runTest("choosing a frame uses the default size, then keeps the size and margins for another one", function()
    local draft = ProfileDraft.new(nil)
    draft:toggleFrame("rf_19")
    local frame = draft:getOrnamentSettings().frame
    assertEqual(frame.frame_id, "rf_19")
    assertEqual(frame.size_percent, 60)
    assertEqual(frame.margin_percents.bottom, 0)
    draft:setFrameSize(80)
    draft:setFrameMargin("bottom", 4)
    draft:toggleFrame("cf_13")
    frame = draft:getOrnamentSettings().frame
    assertEqual(frame.frame_id, "cf_13")
    assertEqual(frame.size_percent, 80)
    assertEqual(frame.margin_percents.bottom, 4)
end)

runTest("choosing the chosen frame takes it off", function()
    local draft = ProfileDraft.new({ id = PROFILE_ID, frame = { frame_id = "rf_19" } })
    draft:toggleFrame("rf_19")
    assertEqual(draft:getOrnamentSettings().frame, nil)
    assertEqual(draft:isModified(), true)
end)

runTest("a changed frame, size or margin is a modification, changing it back is not", function()
    local draft = ProfileDraft.new({ id = PROFILE_ID, frame = { frame_id = "rf_19" } })
    assertEqual(draft:isModified(), false)
    draft:setFrameMargin("top", 2)
    assertEqual(draft:isModified(), true, "margin:")
    draft:setFrameMargin("top", 0)
    assertEqual(draft:isModified(), false, "margin back:")
    draft:setFrameSize(1000)
    assertEqual(draft:getOrnamentSettings().frame.size_percent, 150)
    assertEqual(draft:isModified(), true, "size:")
    draft:setFrameSize(60)
    draft:toggleFrame("cf_13")
    assertEqual(draft:isModified(), true, "frame:")
end)

runTest("size and margins without a frame are ignored", function()
    local draft = ProfileDraft.new(nil)
    draft:setFrameSize(80)
    draft:setFrameMargin("top", 2)
    assertEqual(draft:getOrnamentSettings().frame, nil)
    assertEqual(draft:isModified(), false)
end)

runTest("a corner's first image gets the default values, the next one keeps the corner's values", function()
    local draft = ProfileDraft.new(nil)
    draft:toggleCorner("top_left", "rc_01")
    local corner = draft:getOrnamentSettings().corners.top_left
    assertEqual(corner.size_percent, 30)
    assertEqual(corner.is_flipped_horizontally, false)
    draft:setCornerSize("top_left", 45)
    draft:setCornerFlippedHorizontally("top_left", true)
    draft:setCornerFlippedVertically("top_left", true)
    draft:setCornerHorizontalMargin("top_left", 3)
    draft:setCornerVerticalMargin("top_left", 6)
    draft:toggleCorner("top_left", "hm_007")
    draft:toggleCorner("bottom_right", "rc_01")
    local corners = draft:copyOrnaments().corners
    assertEqual(corners.top_left.corner_id, "hm_007")
    assertEqual(corners.top_left.size_percent, 45)
    assertEqual(corners.top_left.is_flipped_horizontally, true)
    assertEqual(corners.top_left.is_flipped_vertically, true)
    assertEqual(corners.bottom_right.size_percent, 30, "other corner:")
    assertEqual(corners.top_left.horizontal_margin_percent, 3)
    assertEqual(corners.top_left.vertical_margin_percent, 6)
    assertEqual(corners.bottom_right.horizontal_margin_percent, 0, "other corner:")
    assertEqual(corners.bottom_right.vertical_margin_percent, 0, "other corner:")
end)

runTest("a corner's own image empties it, the last one takes the corners off", function()
    local draft = ProfileDraft.new({
        id = PROFILE_ID,
        corners = { top_left = { corner_id = "rc_01" }, top_right = { corner_id = "rc_01" } },
    })
    assertEqual(draft:hasOrnament(), true)
    draft:toggleCorner("top_left", "rc_01")
    assertEqual(draft:getOrnamentSettings().corners.top_left, nil)
    assertEqual(draft:isModified(), true)
    draft:toggleCorner("top_right", "rc_01")
    assertEqual(draft:getOrnamentSettings().corners, nil)
    assertEqual(draft:hasOrnament(), false)
end)

runTest("corners take the frame off, and emptying them brings the profile's frame back", function()
    local draft = ProfileDraft.new({ id = PROFILE_ID, frame = { frame_id = "rf_19", size_percent = 80 } })
    draft:toggleCorner("top_left", "rc_01")
    assertEqual(draft:getOrnamentSettings().frame, nil)
    draft:toggleCorner("top_left", "rc_01")
    assertEqual(draft:getOrnamentSettings().frame.size_percent, 80)
    assertEqual(draft:isModified(), false)
end)

runTest("a frame takes the corners off, and taking it off brings the profile's corners back", function()
    local draft = ProfileDraft.new({ id = PROFILE_ID, corners = { top_left = { corner_id = "rc_01" } } })
    draft:toggleFrame("rf_19")
    assertEqual(draft:getOrnamentSettings().corners, nil)
    draft:toggleFrame("rf_19")
    assertEqual(draft:getOrnamentSettings().corners.top_left.corner_id, "rc_01")
    assertEqual(draft:isModified(), false)
end)

runTest("the corner setters ignore an empty corner", function()
    local draft = ProfileDraft.new(nil)
    draft:setCornerSize("top_left", 50)
    draft:setCornerHorizontalMargin("top_left", 3)
    draft:setCornerVerticalMargin("top_left", 3)
    assertEqual(draft:isModified(), false, "no corners:")
    draft:toggleCorner("top_left", "rc_01")
    draft:setCornerSize("top_right", 50)
    assertEqual(draft:getOrnamentSettings().corners.top_right, nil)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
