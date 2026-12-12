-- Finds where chapters start, using the book's table of contents.
--
-- A TOC entry often points at the start of a file rather than at the heading, so each entry is moved to the
-- chapter's first visible word and then to its block element. An entry whose first word lies in a later file
-- is an image-only page (a cover, an illustration) and is skipped.
--
-- Result: a list of { start_selector, fragment_index }, one per distinct chapter start, in TOC order.
local PluginLogger = require("fleuron/core/plugin_logger")
local ValueTypes = require("fleuron/core/value_types")
local XPointerSelector = require("fleuron/core/xpointer_selector")

local ChapterLocator = {}

local function resolveStartXPointer(toc_xpointer, findFirstWordXPointer)
    if not findFirstWordXPointer then
        return toc_xpointer
    end
    local first_word_xpointer = findFirstWordXPointer(toc_xpointer)
    if not first_word_xpointer then
        return toc_xpointer
    end
    if XPointerSelector.readFragmentIndex(first_word_xpointer) ~= XPointerSelector.readFragmentIndex(toc_xpointer) then
        return nil
    end
    return first_word_xpointer
end

-- Builds the chapter list; findFirstWordXPointer is optional.
function ChapterLocator.buildChapters(toc_entries, findFirstWordXPointer)
    local chapters = {}
    local seen_selectors = {}
    for _index, toc_entry in ipairs(toc_entries or {}) do
        local start_xpointer = toc_entry.xpointer and resolveStartXPointer(toc_entry.xpointer, findFirstWordXPointer)
        local start_selector = XPointerSelector.convertToSelector(start_xpointer)
        if start_selector and not seen_selectors[start_selector] then
            seen_selectors[start_selector] = true
            table.insert(chapters, {
                start_selector = start_selector,
                fragment_index = XPointerSelector.readFragmentIndex(start_xpointer),
            })
        end
    end
    return chapters
end

-- Reads the open book's TOC and builds its chapter list.
function ChapterLocator.locateChapters(ui)
    if not ui.toc then
        return {}
    end
    ui.toc:fillToc()
    local document = ui.document
    local function findFirstWordXPointer(xpointer)
        local has_succeeded, first_word_xpointer = pcall(document.getNextVisibleWordStart, document, xpointer)
        if not has_succeeded then
            PluginLogger.warn("cannot find the first word of", xpointer, first_word_xpointer)
            return nil
        end
        if not ValueTypes.isNonEmptyString(first_word_xpointer) then
            return nil
        end
        return first_word_xpointer
    end
    return ChapterLocator.buildChapters(ui.toc.toc, findFirstWordXPointer)
end

return ChapterLocator
