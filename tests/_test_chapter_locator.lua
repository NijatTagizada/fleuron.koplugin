-- Usage: cd into the plugin dir, then `lua tests/_test_chapter_locator.lua`.
local warning_count = 0
package.loaded["logger"] = {
    dbg = function() end, info = function() end, err = function() end,
    warn = function() warning_count = warning_count + 1 end,
}
package.loaded["fleuron/core/xpointer_selector"] = dofile("fleuron/core/xpointer_selector.lua")

local ChapterLocator = dofile("fleuron/core/chapter_locator.lua")

local SECOND_FILE_XPOINTER = "/body/DocFragment[2]"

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

runTest("first word pointer moves the chapter start to the heading", function()
    local resolved_xpointers = {}
    local chapters = ChapterLocator.buildChapters(
        { { xpointer = "/body[1]/DocFragment[4].0" } },
        function(xpointer)
            table.insert(resolved_xpointers, xpointer)
            return "/body/DocFragment[4]/body/h1/span/text().0"
        end)
    assertEqual(resolved_xpointers[1], "/body[1]/DocFragment[4].0")
    assertEqual(chapters[1].start_selector, "DocFragment:nth-of-type(4) > body:nth-of-type(1) > h1:nth-of-type(1)")
    assertEqual(chapters[1].fragment_index, 4)
end)

runTest("missing first word keeps the TOC pointer", function()
    local chapters = ChapterLocator.buildChapters(
        { { xpointer = SECOND_FILE_XPOINTER } }, function() return nil end)
    assertEqual(chapters[1].start_selector, "DocFragment:nth-of-type(2) > body")
end)

runTest("entry whose first word lies in a later fragment is skipped", function()
    local chapters = ChapterLocator.buildChapters(
        { { xpointer = "/body/DocFragment[2].0" }, { xpointer = "/body/DocFragment[4].0" } },
        function() return "/body/DocFragment[4]/body/div/p[1]/span/text().0" end)
    assertEqual(#chapters, 1)
    assertEqual(chapters[1].fragment_index, 4)
end)

runTest("duplicates and entries without a usable pointer are skipped", function()
    local chapters = ChapterLocator.buildChapters({
        { xpointer = SECOND_FILE_XPOINTER },
        { xpointer = SECOND_FILE_XPOINTER },
        { title = "no xpointer" },
        { xpointer = "#_doc_fragment_9" },
        { xpointer = "/body/DocFragment[3]/body/h1" },
    })
    assertEqual(#chapters, 2)
    assertEqual(chapters[1].start_selector, "DocFragment:nth-of-type(2) > body")
    assertEqual(chapters[2].fragment_index, 3)
end)

runTest("no TOC gives no chapters", function()
    assertEqual(#ChapterLocator.buildChapters(nil), 0)
    assertEqual(#ChapterLocator.locateChapters({}), 0)
end)

runTest("locateChapters reads the TOC and survives a failing first word lookup", function()
    local fake_ui = {
        toc = {
            toc = {},
            fillToc = function(toc_module)
                toc_module.toc = { { xpointer = "/body/DocFragment[5]" }, { xpointer = "/body/DocFragment[6]" } }
            end,
        },
        document = {
            getNextVisibleWordStart = function(_document, xpointer)
                if xpointer == "/body/DocFragment[6]" then
                    error("broken fragment")
                end
                return "/body/DocFragment[5]/body/h2/text().0"
            end,
        },
    }
    warning_count = 0
    local chapters = ChapterLocator.locateChapters(fake_ui)
    assertEqual(#chapters, 2)
    assertEqual(chapters[1].start_selector, "DocFragment:nth-of-type(5) > body:nth-of-type(1) > h2:nth-of-type(1)")
    assertEqual(chapters[2].start_selector, "DocFragment:nth-of-type(6) > body")
    assertEqual(warning_count, 1)
end)

runTest("locateChapters treats an empty first word pointer as not found", function()
    local fake_ui = {
        toc = {
            fillToc = function(toc_module)
                toc_module.toc = { { xpointer = "/body/DocFragment[3]" } }
            end,
        },
        document = { getNextVisibleWordStart = function() return "" end },
    }
    local chapters = ChapterLocator.locateChapters(fake_ui)
    assertEqual(chapters[1].start_selector, "DocFragment:nth-of-type(3) > body")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
