-- Usage: cd into the plugin dir, then `lua tests/_test_spike_css_builder.lua`.
local CssBuilder = dofile("spike/css_builder.lua")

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

runTest("xpointer to heading inside a fragment", function()
    assertEqual(CssBuilder.convertXPointerToSelector("/body/DocFragment[3]/body/div/h1/text().0"),
        "DocFragment:nth-of-type(3) > body:nth-of-type(1) > div:nth-of-type(1) > h1:nth-of-type(1)")
end)

runTest("xpointer to a paragraph with sibling index", function()
    assertEqual(CssBuilder.convertXPointerToSelector("/body/DocFragment[12]/body/p[4]"),
        "DocFragment:nth-of-type(12) > body:nth-of-type(1) > p:nth-of-type(4)")
end)

runTest("xpointer to a whole fragment", function()
    assertEqual(CssBuilder.convertXPointerToSelector("/body/DocFragment[2]"), "DocFragment:nth-of-type(2) > body")
end)

runTest("xpointer with element offset is trimmed", function()
    assertEqual(CssBuilder.convertXPointerToSelector("/body/DocFragment[2]/body/h2.0"),
        "DocFragment:nth-of-type(2) > body:nth-of-type(1) > h2:nth-of-type(1)")
end)

runTest("xpointer with indexed root and fragment offset", function()
    assertEqual(CssBuilder.convertXPointerToSelector("/body[1]/DocFragment[4].0"), "DocFragment:nth-of-type(4) > body")
end)

runTest("pointer inside inline spans moves up to the enclosing block", function()
    assertEqual(CssBuilder.convertXPointerToSelector("/body[1]/DocFragment[4]/body/div/div[2]/p[1]/span[3]/text().0"),
        "DocFragment:nth-of-type(4) > body:nth-of-type(1) > div:nth-of-type(1) > div:nth-of-type(2) > p:nth-of-type(1)")
end)

runTest("resolver moves a fragment pointer to the heading it returns", function()
    local resolved_pointers = {}
    local chapter_selectors = CssBuilder.buildChapterSelectors(
        { { xpointer = "/body[1]/DocFragment[4].0" } },
        function(xpointer)
            table.insert(resolved_pointers, xpointer)
            return "/body/DocFragment[4]/body/h1/span/text().0"
        end)
    assertEqual(resolved_pointers[1], "/body[1]/DocFragment[4].0")
    assertEqual(chapter_selectors[1], "DocFragment:nth-of-type(4) > body:nth-of-type(1) > h1:nth-of-type(1)")
end)

runTest("resolver returning nil keeps the original pointer", function()
    local chapter_selectors = CssBuilder.buildChapterSelectors(
        { { xpointer = "/body/DocFragment[2]" } }, function() return nil end)
    assertEqual(chapter_selectors[1], "DocFragment:nth-of-type(2) > body")
end)

runTest("unknown inline element moves up to the paragraph", function()
    assertEqual(CssBuilder.convertXPointerToSelector("/body/DocFragment[7]/body/div/div/div[1]/p[1]/span/st/span/text().0"),
        "DocFragment:nth-of-type(7) > body:nth-of-type(1) > div:nth-of-type(1) > div:nth-of-type(1) > div:nth-of-type(1) > p:nth-of-type(1)")
end)

runTest("entry whose first word lies in a later fragment is skipped", function()
    local chapter_selectors = CssBuilder.buildChapterSelectors(
        { { xpointer = "/body/DocFragment[2].0" }, { xpointer = "/body/DocFragment[4].0" } },
        function() return "/body/DocFragment[4]/body/div/p[1]/span/text().0" end)
    assertEqual(#chapter_selectors, 1)
    assertEqual(chapter_selectors[1], "DocFragment:nth-of-type(4) > body:nth-of-type(1) > div:nth-of-type(1) > p:nth-of-type(1)")
end)

runTest("invalid xpointers give nil", function()
    assertEqual(CssBuilder.convertXPointerToSelector(nil), nil)
    assertEqual(CssBuilder.convertXPointerToSelector("#_doc_fragment_3"), nil)
    assertEqual(CssBuilder.convertXPointerToSelector("/body"), nil)
    assertEqual(CssBuilder.convertXPointerToSelector("/html/DocFragment[1]"), nil)
end)

runTest("chapter selectors skip duplicates and unusable entries", function()
    local chapter_selectors = CssBuilder.buildChapterSelectors({
        { xpointer = "/body/DocFragment[2]" },
        { xpointer = "/body/DocFragment[2]" },
        { title = "no xpointer" },
        { xpointer = "/body/DocFragment[3]/body/h1" },
    })
    assertEqual(#chapter_selectors, 2)
    assertEqual(chapter_selectors[1], "DocFragment:nth-of-type(2) > body")
end)

runTest("test css uses the chosen format for headpiece and tailpiece", function()
    local images = {
        { role = "headpiece", format = "png", base64_data = "HEADPNG" },
        { role = "divider", format = "png", base64_data = "DIVPNG" },
        { role = "tailpiece", format = "png", base64_data = "TAILPNG" },
        { role = "headpiece", format = "svg", base64_data = "HEADSVG" },
    }
    local css_text = CssBuilder.buildTestCss({
        images = images, image_format = "png",
        chapter_selectors = { "DocFragment:nth-of-type(2) > body" }, use_heading_fallback = false,
    })
    assertContains(css_text, "DocFragment:nth-of-type(2) > body::before")
    assertContains(css_text, "data:image/png;base64,HEADPNG")
    assertEqual(css_text:find("DIVPNG", 1, true), nil)
    assertContains(css_text, "TAILPNG")
    assertEqual(css_text:find("HEADSVG", 1, true), nil)
end)

runTest("tailpiece only goes to chapter fragments", function()
    local css_text = CssBuilder.buildTestCss({
        images = { { role = "tailpiece", format = "png", base64_data = "TAILPNG" } },
        image_format = "png", use_heading_fallback = false,
        chapter_selectors = { "DocFragment:nth-of-type(4) > body:nth-of-type(1) > p:nth-of-type(1)", "DocFragment:nth-of-type(4) > body" },
    })
    assertContains(css_text, "DocFragment:nth-of-type(4) > body > *:last-child::after {")
    assertEqual(select(2, css_text:gsub("last%-child::after", "")), 1)
    assertEqual(css_text:find("DocFragment > body > *:last-child", 1, true), nil)
end)

runTest("ornament boxes cannot be split across pages", function()
    local css_text = CssBuilder.buildTestCss({
        images = {
            { role = "headpiece", format = "png", base64_data = "HEADPNG" },
            { role = "tailpiece", format = "png", base64_data = "TAILPNG" },
        },
        image_format = "png", use_heading_fallback = false,
        chapter_selectors = { "DocFragment:nth-of-type(4) > body" },
    })
    assertEqual(select(2, css_text:gsub("page%-break%-inside: avoid", "")), 2)
    assertEqual(css_text:find("[^%-]height: "), nil)
    assertContains(css_text, "line-height: 3em")
    assertContains(css_text, "page-break-after: avoid")
    assertContains(css_text, "page-break-before: avoid")
end)

runTest("svg format uses the svg mime type", function()
    local css_text = CssBuilder.buildTestCss({
        images = { { role = "headpiece", format = "svg", base64_data = "HEADSVG" } },
        image_format = "svg", chapter_selectors = {}, use_heading_fallback = true,
    })
    assertContains(css_text, "h1::before")
    assertContains(css_text, "data:image/svg+xml;base64,HEADSVG")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
