-- Usage: cd into the plugin dir, then `lua tests/_test_frame_limits.lua`.
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
local FrameCatalog = require("fleuron/core/frame_catalog")
local NineSliceLayout = require("fleuron/core/nine_slice_layout")
local FrameLimits = dofile("fleuron/core/frame_limits.lua")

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

local FRAME_ID = "rf_19"

local function describeMargins(frame_settings)
    local margin_percents = frame_settings.margin_percents
    return table.concat({ margin_percents.left, margin_percents.top, margin_percents.right, margin_percents.bottom }, " ")
end

runTest("values inside the limits are copied without sharing tables", function()
    local saved_settings = {
        frame_id = FRAME_ID,
        size_percent = 80,
        margin_percents = { left = 1, top = 2, right = 3, bottom = 4 },
    }
    local frame_settings = FrameLimits.clampFrame(saved_settings)
    assertEqual(frame_settings.frame_id, FRAME_ID)
    assertEqual(frame_settings.size_percent, 80)
    assertEqual(describeMargins(frame_settings), "1 2 3 4")
    assertEqual(frame_settings ~= saved_settings, true, "own table:")
    assertEqual(frame_settings.margin_percents ~= saved_settings.margin_percents, true, "own margins:")
end)

runTest("values outside the limits are moved inside", function()
    local frame_settings = FrameLimits.clampFrame({
        frame_id = FRAME_ID,
        size_percent = 1000,
        margin_percents = { left = -5, top = 50, right = 0, bottom = 10 },
    })
    assertEqual(frame_settings.size_percent, 150)
    assertEqual(describeMargins(frame_settings), "0 10 0 10")
    assertEqual(FrameLimits.clampFrame({ frame_id = FRAME_ID, size_percent = 1 }).size_percent, 50)
end)

runTest("values are rounded to the step", function()
    local frame_settings = FrameLimits.clampFrame({
        frame_id = FRAME_ID,
        size_percent = 73.4,
        margin_percents = { left = 1.4, top = 1.6, right = 0, bottom = 0 },
    })
    assertEqual(frame_settings.size_percent, 75)
    assertEqual(describeMargins(frame_settings), "1 2 0 0")
end)

runTest("missing or broken values get the default size and no margins", function()
    assertEqual(FrameLimits.clampFrame({ frame_id = FRAME_ID }).size_percent, 60)
    local frame_settings = FrameLimits.clampFrame({
        frame_id = FRAME_ID,
        size_percent = "80",
        margin_percents = "broken",
    })
    assertEqual(frame_settings.size_percent, 60)
    assertEqual(describeMargins(frame_settings), "0 0 0 0")
    assertEqual(describeMargins(FrameLimits.clampFrame({ frame_id = FRAME_ID, margin_percents = { top = {} } })),
        "0 0 0 0")
end)

runTest("no settings, broken settings and an unknown frame give nil", function()
    assertEqual(FrameLimits.clampFrame(nil), nil)
    assertEqual(FrameLimits.clampFrame("broken"), nil)
    assertEqual(FrameLimits.clampFrame({}), nil)
    assertEqual(FrameLimits.clampFrame({ frame_id = "rf_99" }), nil)
    assertEqual(FrameLimits.clampFrame({ frame_id = {} }), nil)
end)

runTest("at the largest size and margins every frame still has room for its edges", function()
    for file_name in io.popen('ls "fleuron/frames"'):lines() do
        local frame_id = file_name:match("^(.+)%.png$")
        local frame_settings = FrameLimits.clampFrame({
            frame_id = frame_id,
            size_percent = 1000,
            margin_percents = { left = 100, top = 100, right = 100, bottom = 100 },
        })
        local pieces = NineSliceLayout.listPieces(FrameCatalog.findFrame(frame_id), frame_settings, 600, 600)
        for piece_index, piece in ipairs(pieces) do
            assertEqual(piece.width > 0 and piece.height > 0, true, frame_id .. " piece " .. piece_index .. ":")
        end
    end
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
