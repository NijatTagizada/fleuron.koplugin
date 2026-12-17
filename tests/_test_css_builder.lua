-- Usage: cd into the plugin dir, then `lua tests/_test_css_builder.lua`.
local HeadpiecePosition = require("fleuron/core/headpiece_position")
local CssBuilder = dofile("fleuron/core/css_builder.lua")

local HEADPIECE_PNG = "HEADPNG"
local TAILPIECE_PNG = "TAILPNG"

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
local function countOccurrences(haystack, needle)
    local occurrence_count = 0
    local search_start = 1
    while true do
        local found_at = haystack:find(needle, search_start, true)
        if not found_at then
            return occurrence_count
        end
        occurrence_count = occurrence_count + 1
        search_start = found_at + #needle
    end
end

local HEADING_SELECTOR = "DocFragment:nth-of-type(4) > body:nth-of-type(1) > h2:nth-of-type(1)"
local WHOLE_FRAGMENT_SELECTOR = "DocFragment:nth-of-type(6) > body"
local CHAPTERS = {
    { start_selector = HEADING_SELECTOR, fragment_index = 4 },
    { start_selector = WHOLE_FRAGMENT_SELECTOR, fragment_index = 6 },
}

local function buildHeadpiece(position)
    return { image_base64 = HEADPIECE_PNG, height_in_em = 3, space_above_in_em = 0.5, space_below_in_em = 0.8, position = position }
end
local TAILPIECE = { image_base64 = TAILPIECE_PNG, height_in_em = 2.2, space_above_in_em = 1, space_below_in_em = 0 }

runTest("headpiece above goes before every chapter start in one rule", function()
    local css_text = CssBuilder.buildCss({ chapters = CHAPTERS, headpiece = buildHeadpiece(HeadpiecePosition.ABOVE) })
    assertContains(css_text, HEADING_SELECTOR .. "::before,\n" .. WHOLE_FRAGMENT_SELECTOR .. "::before {")
    assertEqual(countOccurrences(css_text, HEADPIECE_PNG), 1)
    assertContains(css_text, "page-break-after: avoid;")
    assertEqual(css_text:find("::after", 1, true), nil)
end)

runTest("headpiece below goes after the heading", function()
    local css_text = CssBuilder.buildCss({ chapters = { CHAPTERS[1] }, headpiece = buildHeadpiece(HeadpiecePosition.BELOW) })
    assertContains(css_text, HEADING_SELECTOR .. "::after {")
    assertContains(css_text, "page-break-before: avoid;")
    assertEqual(css_text:find("::before", 1, true), nil)
end)

runTest("headpiece below a whole fragment stays above it", function()
    local css_text = CssBuilder.buildCss({ chapters = { CHAPTERS[2] }, headpiece = buildHeadpiece(HeadpiecePosition.BELOW) })
    assertContains(css_text, WHOLE_FRAGMENT_SELECTOR .. "::before {")
    assertEqual(css_text:find("::after", 1, true), nil)
end)

runTest("headpiece on both sides gives two rules", function()
    local css_text = CssBuilder.buildCss({ chapters = CHAPTERS, headpiece = buildHeadpiece(HeadpiecePosition.BOTH) })
    assertContains(css_text, HEADING_SELECTOR .. "::before,\n" .. WHOLE_FRAGMENT_SELECTOR .. "::before {")
    assertContains(css_text, HEADING_SELECTOR .. "::after {")
    assertEqual(countOccurrences(css_text, HEADPIECE_PNG), 2)
end)

runTest("headpiece position defaults to above", function()
    local css_text = CssBuilder.buildCss({ chapters = { CHAPTERS[1] }, headpiece = buildHeadpiece(nil) })
    assertContains(css_text, HEADING_SELECTOR .. "::before {")
end)

runTest("tailpiece goes once to the end of each chapter file", function()
    local css_text = CssBuilder.buildCss({
        chapters = {
            { start_selector = HEADING_SELECTOR, fragment_index = 4 },
            { start_selector = "DocFragment:nth-of-type(4) > body:nth-of-type(1) > p:nth-of-type(9)", fragment_index = 4 },
            { start_selector = WHOLE_FRAGMENT_SELECTOR, fragment_index = 6 },
        },
        tailpiece = TAILPIECE,
    })
    assertContains(css_text, "DocFragment:nth-of-type(4) > body > *:last-child::after,\n"
        .. "DocFragment:nth-of-type(6) > body > *:last-child::after {")
    assertEqual(countOccurrences(css_text, "last-child::after"), 2)
    assertEqual(countOccurrences(css_text, TAILPIECE_PNG), 1)
end)

runTest("ornament boxes cannot be split across pages", function()
    local css_text = CssBuilder.buildCss({ chapters = CHAPTERS, headpiece = buildHeadpiece(HeadpiecePosition.ABOVE), tailpiece = TAILPIECE })
    assertEqual(countOccurrences(css_text, "page-break-inside: avoid"), 2)
    assertEqual(css_text:find("[^%-]height: "), nil)
    assertContains(css_text, 'content: "\194\160";')
    assertContains(css_text, "line-height: 3em;")
    assertContains(css_text, "line-height: 2.2em;")
    assertContains(css_text, "page-break-before: avoid;")
end)

runTest("space above and below become the box margins", function()
    local css_text = CssBuilder.buildCss({ chapters = CHAPTERS, headpiece = buildHeadpiece(HeadpiecePosition.ABOVE), tailpiece = TAILPIECE })
    assertContains(css_text, "margin: 0.5em 0 0.8em 0;")
    assertContains(css_text, "margin: 1em 0 0em 0;")
end)

runTest("ornament is embedded as a png data uri", function()
    local css_text = CssBuilder.buildCss({ chapters = CHAPTERS, headpiece = buildHeadpiece(HeadpiecePosition.ABOVE) })
    assertContains(css_text, 'background-image: url("data:image/png;base64,' .. HEADPIECE_PNG .. '");')
    assertContains(css_text, "background-size: contain;")
end)

runTest("nothing to decorate gives empty css", function()
    assertEqual(CssBuilder.buildCss({ chapters = CHAPTERS }), "")
    assertEqual(CssBuilder.buildCss({ chapters = {}, headpiece = buildHeadpiece(HeadpiecePosition.BOTH), tailpiece = TAILPIECE }), "")
    assertEqual(CssBuilder.buildCss({ headpiece = buildHeadpiece(HeadpiecePosition.ABOVE) }), "")
end)

runTest("incomplete ornament is skipped instead of failing", function()
    local css_text = CssBuilder.buildCss({
        chapters = CHAPTERS,
        headpiece = { height_in_em = 3, position = HeadpiecePosition.ABOVE },
        tailpiece = TAILPIECE,
    })
    assertEqual(css_text:find("::before", 1, true), nil)
    assertContains(css_text, TAILPIECE_PNG)
    assertEqual(CssBuilder.buildCss({ chapters = CHAPTERS, headpiece = { image_base64 = HEADPIECE_PNG } }), "")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
