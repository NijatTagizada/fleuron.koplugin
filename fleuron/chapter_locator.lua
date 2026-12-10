local XPointerSelector = require("fleuron/xpointer_selector")
local logger = require("logger")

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
        -- The first word lies in a later file: this entry is an image-only page such as a cover.
        return nil
    end
    return first_word_xpointer
end

-- findFirstWordXPointer(xpointer) moves a TOC pointer to the chapter's first visible word; it may be nil.
-- Returns a list of { start_selector, fragment_index }, one per distinct chapter start, in TOC order.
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

function ChapterLocator.locateChapters(ui)
    if not ui.toc then
        return {}
    end
    ui.toc:fillToc()
    local document = ui.document
    local function findFirstWordXPointer(xpointer)
        local has_succeeded, first_word_xpointer = pcall(document.getNextVisibleWordStart, document, xpointer)
        if not has_succeeded then
            logger.warn("Fleuron: cannot find the first word of", xpointer, first_word_xpointer)
            return nil
        end
        return first_word_xpointer
    end
    return ChapterLocator.buildChapters(ui.toc.toc, findFirstWordXPointer)
end

return ChapterLocator
