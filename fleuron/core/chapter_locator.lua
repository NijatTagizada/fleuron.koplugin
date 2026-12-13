-- Finds where chapters start, using the book's table of contents.
--
-- A TOC entry often points at the start of a file rather than at the heading, so each entry is moved to the
-- chapter's first visible word and then to its block element. An entry whose first word lies in a later file
-- is an image-only page (a cover, an illustration) and is skipped. A heading that follows the previous
-- chapter's heading in the same file with no text between (a part title and its first chapter) is skipped too,
-- so the pair gets one ornament, above the first heading.
--
-- Result: a list of { start_selector, fragment_index }, one per distinct chapter start, in TOC order.
local sha2 = require("ffi/sha2")
local PluginLogger = require("fleuron/core/plugin_logger")
local ValueTypes = require("fleuron/core/value_types")
local XPointerSelector = require("fleuron/core/xpointer_selector")

local ChapterLocator = {}

-- Part of the TOC signature: raise it when these rules change, so saved chapter lists are found again.
local CHAPTER_RULES_VERSION = "2"
-- How many words of a heading are walked to find where it ends; a longer block is not a heading.
local MAXIMUM_HEADING_WORDS = 40

local function resolveStartXPointer(toc_xpointer, findNextWordXPointer)
    if not findNextWordXPointer then
        return toc_xpointer
    end
    local first_word_xpointer = findNextWordXPointer(toc_xpointer)
    if not first_word_xpointer then
        return toc_xpointer
    end
    if XPointerSelector.readFragmentIndex(first_word_xpointer) ~= XPointerSelector.readFragmentIndex(toc_xpointer) then
        return nil
    end
    return first_word_xpointer
end

-- True when the first word after the chapter's heading block is in the next chapter's heading, in the same file.
local function isDirectlyFollowedBy(chapter_start, next_chapter_start, findNextWordXPointer)
    if chapter_start.fragment_index ~= next_chapter_start.fragment_index then
        return false
    end
    local word_xpointer = chapter_start.start_xpointer
    for _word_count = 1, MAXIMUM_HEADING_WORDS do
        word_xpointer = findNextWordXPointer(word_xpointer)
        local word_selector = XPointerSelector.convertToSelector(word_xpointer)
        if word_selector ~= chapter_start.start_selector then
            return word_selector == next_chapter_start.start_selector
        end
    end
    return false
end

-- Builds the chapter list; findNextWordXPointer (the start of the next visible word after an xpointer) is optional.
function ChapterLocator.buildChapters(toc_entries, findNextWordXPointer)
    local chapters = {}
    local seen_selectors = {}
    local previous_chapter_start
    for _index, toc_entry in ipairs(toc_entries or {}) do
        local start_xpointer = toc_entry.xpointer and resolveStartXPointer(toc_entry.xpointer, findNextWordXPointer)
        local start_selector = XPointerSelector.convertToSelector(start_xpointer)
        if start_selector and not seen_selectors[start_selector] then
            seen_selectors[start_selector] = true
            local chapter_start = {
                start_xpointer = start_xpointer,
                start_selector = start_selector,
                fragment_index = XPointerSelector.readFragmentIndex(start_xpointer),
            }
            local is_part_of_previous_heading = previous_chapter_start and findNextWordXPointer
                and isDirectlyFollowedBy(previous_chapter_start, chapter_start, findNextWordXPointer)
            if not is_part_of_previous_heading then
                table.insert(chapters, { start_selector = start_selector, fragment_index = chapter_start.fragment_index })
            end
            previous_chapter_start = chapter_start
        end
    end
    return chapters
end

-- The open book's TOC entries; KOReader reads them again after a TOC reset.
local function readTocEntries(ui)
    if not ui.toc then
        return {}
    end
    ui.toc:fillToc()
    return ui.toc.toc or {}
end

-- A short fingerprint of the TOC entries' positions and the rules: when it changes, the chapters must be located again.
function ChapterLocator.readTocSignature(ui)
    local signature_parts = { CHAPTER_RULES_VERSION }
    for _index, toc_entry in ipairs(readTocEntries(ui)) do
        table.insert(signature_parts, tostring(toc_entry.xpointer))
    end
    return sha2.md5(table.concat(signature_parts, "\n"))
end

-- Reads the open book's TOC and builds its chapter list.
function ChapterLocator.locateChapters(ui)
    local toc_entries = readTocEntries(ui)
    local document = ui.document
    local function findNextWordXPointer(xpointer)
        local has_succeeded, next_word_xpointer = pcall(document.getNextVisibleWordStart, document, xpointer)
        if not has_succeeded then
            PluginLogger.warn("cannot find the next word after", xpointer, next_word_xpointer)
            return nil
        end
        if not ValueTypes.isNonEmptyString(next_word_xpointer) then
            return nil
        end
        return next_word_xpointer
    end
    return ChapterLocator.buildChapters(toc_entries, findNextWordXPointer)
end

return ChapterLocator
