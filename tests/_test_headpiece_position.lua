-- Usage: cd into the plugin dir, then `lua tests/_test_headpiece_position.lua`.
local HeadpiecePosition = dofile("fleuron/core/headpiece_position.lua")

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

runTest("each position is above, below or both", function()
    assertEqual(HeadpiecePosition.isAbove(HeadpiecePosition.ABOVE), true)
    assertEqual(HeadpiecePosition.isBelow(HeadpiecePosition.ABOVE), false)
    assertEqual(HeadpiecePosition.isAbove(HeadpiecePosition.BELOW), false)
    assertEqual(HeadpiecePosition.isBelow(HeadpiecePosition.BELOW), true)
    assertEqual(HeadpiecePosition.isAbove(HeadpiecePosition.BOTH), true)
    assertEqual(HeadpiecePosition.isBelow(HeadpiecePosition.BOTH), true)
end)

runTest("a missing or unknown position means above", function()
    assertEqual(HeadpiecePosition.isAbove(nil), true)
    assertEqual(HeadpiecePosition.isBelow(nil), false)
    assertEqual(HeadpiecePosition.isAbove("middle"), true)
    assertEqual(HeadpiecePosition.isBelow("middle"), false)
end)

runTest("resolve keeps known positions and turns anything else into above", function()
    assertEqual(HeadpiecePosition.resolve(HeadpiecePosition.BELOW), HeadpiecePosition.BELOW)
    assertEqual(HeadpiecePosition.resolve(HeadpiecePosition.BOTH), HeadpiecePosition.BOTH)
    assertEqual(HeadpiecePosition.resolve(nil), HeadpiecePosition.ABOVE)
    assertEqual(HeadpiecePosition.resolve(3), HeadpiecePosition.ABOVE)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
