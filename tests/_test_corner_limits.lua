-- Usage: cd into the plugin dir, then `lua tests/_test_corner_limits.lua`.
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["fleuron/core/custom_ornament_folder"] = {
    CORNERS = { findImagePath = function() return nil end },
}
local CornerLimits = dofile("fleuron/core/corner_limits.lua")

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

runTest("values inside the limits are copied without sharing tables", function()
    local saved_corners = {
        bottom_left = { corner_id = "rc_01", size_percent = 80, horizontal_margin_percent = 4,
            vertical_margin_percent = 7, is_flipped_vertically = true },
    }
    local corners = CornerLimits.clampCorners(saved_corners)
    assertEqual(corners.bottom_left.horizontal_margin_percent, 4)
    assertEqual(corners.bottom_left.vertical_margin_percent, 7)
    assertEqual(corners.bottom_left.corner_id, "rc_01")
    assertEqual(corners.bottom_left.size_percent, 80)
    assertEqual(corners.bottom_left.is_flipped_horizontally, false)
    assertEqual(corners.bottom_left.is_flipped_vertically, true)
    assertEqual(corners.top_left, nil)
    assertEqual(corners.bottom_left ~= saved_corners.bottom_left, true, "own table:")
end)

runTest("sizes are rounded and moved inside the limits, a missing one gets the default", function()
    assertEqual(CornerLimits.clampSize(1), 10)
    assertEqual(CornerLimits.clampSize(1000), 100)
    assertEqual(CornerLimits.clampSize(43), 45)
    assertEqual(CornerLimits.clampSize(nil), 30)
end)

runTest("an ornament in an empty corner gets the default placement", function()
    local corner = CornerLimits.clampCorners({ top_left = { corner_id = "rc_01" } }).top_left
    for field_name, value in pairs(CornerLimits.DEFAULT_PLACEMENT) do
        assertEqual(corner[field_name], value, field_name)
    end
end)

runTest("broken corners are left out, the others stay", function()
    local corners = CornerLimits.clampCorners({
        top_left = { corner_id = "rc_40" },
        top_right = "broken",
        bottom_left = { corner_id = {} },
        bottom_right = { corner_id = "hm_007", horizontal_margin_percent = "broken",
            vertical_margin_percent = 50, is_flipped_horizontally = "yes" },
    })
    assertEqual(corners.bottom_right.horizontal_margin_percent, 0)
    assertEqual(corners.bottom_right.vertical_margin_percent, 10)
    assertEqual(corners.top_left, nil)
    assertEqual(corners.top_right, nil)
    assertEqual(corners.bottom_left, nil)
    assertEqual(corners.bottom_right.corner_id, "hm_007")
    assertEqual(corners.bottom_right.is_flipped_horizontally, false)
end)

runTest("no settings, broken settings and no known corner give nil", function()
    assertEqual(CornerLimits.clampCorners(nil), nil)
    assertEqual(CornerLimits.clampCorners("broken"), nil)
    assertEqual(CornerLimits.clampCorners({ top_left = { corner_id = "rc_99" } }), nil)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
