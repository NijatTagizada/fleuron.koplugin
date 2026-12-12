-- Usage: cd into the plugin dir, then `lua tests/_test_xpointer_selector.lua`.
local XPointerSelector = dofile("fleuron/core/xpointer_selector.lua")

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

runTest("heading inside a fragment", function()
    assertEqual(XPointerSelector.convertToSelector("/body/DocFragment[3]/body/div/h1/text().0"),
        "DocFragment:nth-of-type(3) > body:nth-of-type(1) > div:nth-of-type(1) > h1:nth-of-type(1)")
end)

runTest("paragraph with sibling index", function()
    assertEqual(XPointerSelector.convertToSelector("/body/DocFragment[12]/body/p[4]"),
        "DocFragment:nth-of-type(12) > body:nth-of-type(1) > p:nth-of-type(4)")
end)

runTest("whole fragment targets its inner body", function()
    assertEqual(XPointerSelector.convertToSelector("/body/DocFragment[2]"), "DocFragment:nth-of-type(2) > body")
end)

runTest("element offset is trimmed", function()
    assertEqual(XPointerSelector.convertToSelector("/body/DocFragment[2]/body/h2.0"),
        "DocFragment:nth-of-type(2) > body:nth-of-type(1) > h2:nth-of-type(1)")
end)

runTest("indexed root and fragment offset", function()
    assertEqual(XPointerSelector.convertToSelector("/body[1]/DocFragment[4].0"), "DocFragment:nth-of-type(4) > body")
end)

runTest("pointer inside inline spans moves up to the enclosing block", function()
    assertEqual(XPointerSelector.convertToSelector("/body[1]/DocFragment[4]/body/div/div[2]/p[1]/span[3]/text().0"),
        "DocFragment:nth-of-type(4) > body:nth-of-type(1) > div:nth-of-type(1) > div:nth-of-type(2) > p:nth-of-type(1)")
end)

runTest("unknown inline element moves up to the paragraph", function()
    assertEqual(XPointerSelector.convertToSelector("/body/DocFragment[7]/body/div/div/div[1]/p[1]/span/st/span/text().0"),
        "DocFragment:nth-of-type(7) > body:nth-of-type(1) > div:nth-of-type(1) > div:nth-of-type(1) > div:nth-of-type(1) > p:nth-of-type(1)")
end)

runTest("invalid xpointers give nil", function()
    assertEqual(XPointerSelector.convertToSelector(nil), nil)
    assertEqual(XPointerSelector.convertToSelector("#_doc_fragment_3"), nil)
    assertEqual(XPointerSelector.convertToSelector("/body"), nil)
    assertEqual(XPointerSelector.convertToSelector("/html/DocFragment[1]"), nil)
end)

runTest("fragment index is read as a number", function()
    assertEqual(XPointerSelector.readFragmentIndex("/body[1]/DocFragment[14]/body/p"), 14)
    assertEqual(XPointerSelector.readFragmentIndex("/body/p"), nil)
    assertEqual(XPointerSelector.readFragmentIndex(nil), nil)
end)

runTest("fragment body selector matches what a whole-file xpointer converts to", function()
    local fragment_body_selector = XPointerSelector.buildFragmentBodySelector(3)
    assertEqual(fragment_body_selector, "DocFragment:nth-of-type(3) > body")
    assertEqual(XPointerSelector.convertToSelector("/body/DocFragment[3]"), fragment_body_selector)
end)

runTest("only a selector of a whole book file counts as whole fragment", function()
    assertEqual(XPointerSelector.isWholeFragmentSelector("DocFragment:nth-of-type(3) > body"), true)
    assertEqual(XPointerSelector.isWholeFragmentSelector(
        "DocFragment:nth-of-type(3) > body:nth-of-type(1) > h1:nth-of-type(1)"), false)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
