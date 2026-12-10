-- Usage: cd into the plugin dir, then `lua tests/_test_profile_css.lua`.
package.loaded["fleuron/css_builder"] = dofile("fleuron/css_builder.lua")
package.loaded["fleuron/ornament_catalog"] = {
    findPngBase64 = function(ornament_id)
        return ({ head = "HEADPNG", tail = "TAILPNG" })[ornament_id]
    end,
}
local ProfileCss = dofile("fleuron/profile_css.lua")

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
        headpiece = { ornament_id = "head", height_in_em = 3, space_below_in_em = 0.8, position = "above" },
        tailpiece = { ornament_id = "tail", height_in_em = 2 },
    }, CHAPTERS)
    assertContains(css_text, "DocFragment:nth-of-type(4) > body::before")
    assertContains(css_text, "HEADPNG")
    assertContains(css_text, "TAILPNG")
    assertContains(css_text, "margin: 0em 0 0.8em 0;")
end)

runTest("unknown ornament is left out, the rest still applies", function()
    local css_text = ProfileCss.buildProfileCss({
        headpiece = { ornament_id = "deleted", height_in_em = 3 },
        tailpiece = { ornament_id = "tail", height_in_em = 2 },
    }, CHAPTERS)
    assertEqual(css_text:find("::before", 1, true), nil)
    assertContains(css_text, "TAILPNG")
end)

runTest("profile without ornaments gives empty css", function()
    assertEqual(ProfileCss.buildProfileCss({}, CHAPTERS), "")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
