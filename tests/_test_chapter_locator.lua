-- Usage: cd into the plugin dir, then `lua tests/_test_chapter_locator.lua`.
local warning_count = 0
package.loaded["logger"] = {
    dbg = function() end, info = function() end, err = function() end,
    warn = function() warning_count = warning_count + 1 end,
}
package.loaded["ffi/sha2"] = { md5 = function(text) return "md5(" .. text .. ")" end }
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

-- A word walker over a book given as its words' xpointers in reading order: from a word it gives the next one,
-- from an element pointer the first word inside it, like crengine's getNextVisibleWordStart.
local function buildWordWalker(word_xpointers)
    return function(xpointer)
        for word_index, word_xpointer in ipairs(word_xpointers) do
            if word_xpointer == xpointer then
                return word_xpointers[word_index + 1]
            end
        end
        for _index, word_xpointer in ipairs(word_xpointers) do
            if word_xpointer:sub(1, #xpointer + 1) == xpointer .. "/" then
                return word_xpointer
            end
        end
        return nil
    end
end

local PART_TITLE_XPOINTER = "/body/DocFragment[4]/body/h1"
local FIRST_CHAPTER_XPOINTER = "/body/DocFragment[4]/body/h2[1]"
local SECOND_CHAPTER_XPOINTER = "/body/DocFragment[4]/body/h2[2]"
local PART_FILE_WORDS = {
    PART_TITLE_XPOINTER .. "/text().0",
    PART_TITLE_XPOINTER .. "/text().8",
    FIRST_CHAPTER_XPOINTER .. "/text().0",
    "/body/DocFragment[4]/body/p[1]/text().0",
    SECOND_CHAPTER_XPOINTER .. "/text().0",
    "/body/DocFragment[4]/body/p[2]/text().0",
}

runTest("a chapter heading right after a part title shares its ornament; one after text keeps its own", function()
    local chapters = ChapterLocator.buildChapters({
        { xpointer = PART_TITLE_XPOINTER },
        { xpointer = FIRST_CHAPTER_XPOINTER },
        { xpointer = SECOND_CHAPTER_XPOINTER },
    }, buildWordWalker(PART_FILE_WORDS))
    assertEqual(#chapters, 2)
    assertEqual(chapters[1].start_selector, "DocFragment:nth-of-type(4) > body:nth-of-type(1) > h1:nth-of-type(1)")
    assertEqual(chapters[2].start_selector, "DocFragment:nth-of-type(4) > body:nth-of-type(1) > h2:nth-of-type(2)")
end)

runTest("three headings in a row with no text between get one ornament", function()
    local chapters = ChapterLocator.buildChapters({
        { xpointer = "/body/DocFragment[2]/body/h1" },
        { xpointer = "/body/DocFragment[2]/body/h2" },
        { xpointer = "/body/DocFragment[2]/body/h3" },
    }, buildWordWalker({
        "/body/DocFragment[2]/body/h1/text().0",
        "/body/DocFragment[2]/body/h2/text().0",
        "/body/DocFragment[2]/body/h3/text().0",
        "/body/DocFragment[2]/body/p/text().0",
    }))
    assertEqual(#chapters, 1)
end)

runTest("a chapter starting the next file keeps its ornament after a part title alone in its file", function()
    local chapters = ChapterLocator.buildChapters({
        { xpointer = "/body/DocFragment[3]/body/h1" },
        { xpointer = "/body/DocFragment[4]/body/h2" },
    }, buildWordWalker({
        "/body/DocFragment[3]/body/h1/text().0",
        "/body/DocFragment[4]/body/h2/text().0",
        "/body/DocFragment[4]/body/p/text().0",
    }))
    assertEqual(#chapters, 2)
end)

-- A reader whose TOC holds the given entries.
local function buildFakeUiWithToc(toc_entries)
    return {
        toc = {
            fillToc = function(toc_module) toc_module.toc = toc_entries end,
        },
    }
end

runTest("TOC signature changes only when the TOC entries' positions change", function()
    local signature = ChapterLocator.readTocSignature(buildFakeUiWithToc({ { xpointer = "/body/DocFragment[2]" } }))
    assertEqual(signature, ChapterLocator.readTocSignature(buildFakeUiWithToc({ { xpointer = "/body/DocFragment[2]" } })))
    assertEqual(signature == ChapterLocator.readTocSignature(buildFakeUiWithToc({ { xpointer = "/body/DocFragment[3]" } })), false)
    assertEqual(signature == ChapterLocator.readTocSignature(buildFakeUiWithToc({
        { xpointer = "/body/DocFragment[2]" }, { title = "no xpointer" },
    })), false)
end)

runTest("TOC signature of a book without a TOC is the empty list's", function()
    assertEqual(ChapterLocator.readTocSignature({}), ChapterLocator.readTocSignature(buildFakeUiWithToc({})))
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
