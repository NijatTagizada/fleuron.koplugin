-- Usage: cd into the plugin dir, then `lua tests/_test_profile_css.lua`.
local HeadpiecePosition = require("fleuron/core/headpiece_position")
local HEADPIECE_ID, TAILPIECE_ID = "head", "tail"
local HEADPIECE_PNG, TAILPIECE_PNG = "HEADPNG", "TAILPNG"
package.loaded["fleuron/core/css_builder"] = dofile("fleuron/core/css_builder.lua")
package.loaded["fleuron/core/ornament_catalog"] = {
    findImageBase64 = function(ornament_id)
        return ({ [HEADPIECE_ID] = HEADPIECE_PNG, [TAILPIECE_ID] = TAILPIECE_PNG })[ornament_id]
    end,
}
local NIGHT_HEADPIECE_PNG = "NIGHTHEADPNG"
package.loaded["fleuron/core/night_ornament_image"] = {
    findPngBase64 = function(ornament_id)
        return ({ [HEADPIECE_ID] = NIGHT_HEADPIECE_PNG })[ornament_id]
    end,
}
local ProfileCss = dofile("fleuron/core/profile_css.lua")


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

local function assertContains(haystack, needle)
    if not tostring(haystack):find(needle, 1, true) then
        error("expected to contain " .. string.format("%q", needle), 2)
    end
end

local CHAPTERS = { { start_selector = "DocFragment:nth-of-type(4) > body", fragment_index = 4 } }

runTest("profile ornaments are looked up by id", function()
    local css_text = ProfileCss.buildProfileCss({
        headpiece = { ornament_id = HEADPIECE_ID, height_in_em = 3, space_below_in_em = 0.75, position = HeadpiecePosition.ABOVE },
        tailpiece = { ornament_id = TAILPIECE_ID, height_in_em = 2 },
    }, CHAPTERS)
    assertContains(css_text, "DocFragment:nth-of-type(4) > body::before")
    assertContains(css_text, HEADPIECE_PNG)
    assertContains(css_text, TAILPIECE_PNG)
    assertContains(css_text, "margin: 0em 0 0.75em 0;")
end)

runTest("unknown ornament is left out, the rest still applies", function()
    local css_text = ProfileCss.buildProfileCss({
        headpiece = { ornament_id = "deleted", height_in_em = 3 },
        tailpiece = { ornament_id = TAILPIECE_ID, height_in_em = 2 },
    }, CHAPTERS)
    assertEqual(css_text:find("::before", 1, true), nil)
    assertContains(css_text, TAILPIECE_PNG)
end)

runTest("sizes from a broken profile are kept inside the limits", function()
    local css_text = ProfileCss.buildProfileCss({
        headpiece = { ornament_id = HEADPIECE_ID, height_in_em = 99, space_above_in_em = -3, space_below_in_em = 1.1 },
    }, CHAPTERS)
    assertContains(css_text, "line-height: 6em;")
    assertContains(css_text, "margin: 0em 0 1em 0;")
end)

runTest("night images are used while images are inverted", function()
    local css_text = ProfileCss.buildProfileCss({
        headpiece = { ornament_id = HEADPIECE_ID, height_in_em = 3 },
    }, CHAPTERS, true)
    assertContains(css_text, NIGHT_HEADPIECE_PNG)
end)

runTest("an ornament without a night image keeps its normal image", function()
    local css_text = ProfileCss.buildProfileCss({
        tailpiece = { ornament_id = TAILPIECE_ID, height_in_em = 2 },
    }, CHAPTERS, true)
    assertContains(css_text, TAILPIECE_PNG)
end)

runTest("normal images are used while images are not inverted", function()
    local css_text = ProfileCss.buildProfileCss({
        headpiece = { ornament_id = HEADPIECE_ID, height_in_em = 3 },
    }, CHAPTERS, false)
    assertEqual(css_text:find(NIGHT_HEADPIECE_PNG, 1, true), nil)
    assertContains(css_text, HEADPIECE_PNG)
end)

runTest("profile without ornaments gives empty css", function()
    assertEqual(ProfileCss.buildProfileCss({}, CHAPTERS), "")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
