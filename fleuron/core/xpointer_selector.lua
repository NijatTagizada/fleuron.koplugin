-- Converts KOReader xpointers (positions in the book's DOM) into crengine CSS selectors,
-- so an ornament can be attached to the element a chapter starts at.
--
-- crengine rules the selectors follow:
-- - A selector starting at the root "body >" never matches, so selectors start at "DocFragment:nth-of-type(N)"
--   (every EPUB HTML file is wrapped in a DocFragment).
-- - DocFragment itself draws no ::before, so a pointer to a whole file targets its inner body.
-- - ::before/::after must sit on a block element, so pointers into inline or unknown elements
--   (span, a, Word's "st", ...) move up to the nearest block element.
--
-- Example: "/body/DocFragment[3]/body/div/h1/text().0"
--       -> "DocFragment:nth-of-type(3) > body:nth-of-type(1) > div:nth-of-type(1) > h1:nth-of-type(1)"
local ValueTypes = require("fleuron/core/value_types")

local XPointerSelector = {}

local BODY_ELEMENT_NAME = "body"
local FRAGMENT_ELEMENT_NAME = "DocFragment"
local CHILD_SEPARATOR = " > "
local WHOLE_FRAGMENT_SUFFIX = CHILD_SEPARATOR .. BODY_ELEMENT_NAME
-- Path step of the DocFragment, right after the root body.
local FRAGMENT_STEP_INDEX = 2

local BLOCK_ELEMENT_NAMES = {
    article = true,
    aside = true,
    blockquote = true,
    body = true,
    center = true,
    div = true,
    figure = true,
    h1 = true,
    h2 = true,
    h3 = true,
    h4 = true,
    h5 = true,
    h6 = true,
    header = true,
    li = true,
    p = true,
    pre = true,
    section = true,
    td = true,
    th = true,
}

local function buildNthOfTypeSelector(element_name, sibling_index)
    return element_name .. ":nth-of-type(" .. sibling_index .. ")"
end

-- Element name of a path step like "div[2]", or nil for a missing step.
local function readElementName(path_step)
    if not path_step then
        return nil
    end
    return path_step:match("^([%w_%-]+)")
end

local function convertPathStepToSelector(path_step)
    local element_name, sibling_index = path_step:match("^([%w_%-]+)%[(%d+)%]$")
    if element_name then
        return buildNthOfTypeSelector(element_name, sibling_index)
    end
    if path_step:match("^[%w_%-]+$") then
        return buildNthOfTypeSelector(path_step, 1)
    end
    return nil
end

-- Element steps only: stops at the text node and drops character offsets like ".0".
local function splitIntoPathSteps(xpointer)
    local path_steps = {}
    for path_step in xpointer:gmatch("[^/]+") do
        if path_step:match("^text%(") then
            break
        end
        table.insert(path_steps, (path_step:gsub("%.%d+$", "")))
    end
    return path_steps
end

-- Returns the selector, or nil when the xpointer is not inside a DocFragment.
function XPointerSelector.convertToSelector(xpointer)
    if not ValueTypes.isString(xpointer) or xpointer:sub(1, 1) ~= "/" then
        return nil
    end
    local path_steps = splitIntoPathSteps(xpointer)
    if readElementName(path_steps[1]) ~= BODY_ELEMENT_NAME
        or readElementName(path_steps[FRAGMENT_STEP_INDEX]) ~= FRAGMENT_ELEMENT_NAME then
        return nil
    end
    while #path_steps > FRAGMENT_STEP_INDEX and not BLOCK_ELEMENT_NAMES[readElementName(path_steps[#path_steps])] do
        table.remove(path_steps)
    end
    local selector_parts = {}
    for step_index = FRAGMENT_STEP_INDEX, #path_steps do
        local step_selector = convertPathStepToSelector(path_steps[step_index])
        if not step_selector then
            return nil
        end
        table.insert(selector_parts, step_selector)
    end
    if #selector_parts == 1 then
        return selector_parts[1] .. WHOLE_FRAGMENT_SUFFIX
    end
    return table.concat(selector_parts, CHILD_SEPARATOR)
end

-- Selector of the body of the book file with this DocFragment number.
function XPointerSelector.buildFragmentBodySelector(fragment_index)
    return buildNthOfTypeSelector(FRAGMENT_ELEMENT_NAME, fragment_index) .. WHOLE_FRAGMENT_SUFFIX
end

-- True when the selector points at a whole book file rather than an element inside it.
function XPointerSelector.isWholeFragmentSelector(selector)
    return selector:sub(- #WHOLE_FRAGMENT_SUFFIX) == WHOLE_FRAGMENT_SUFFIX
end

-- Number of the book file (DocFragment) the xpointer is in, or nil.
function XPointerSelector.readFragmentIndex(xpointer)
    if not ValueTypes.isString(xpointer) then
        return nil
    end
    return tonumber(xpointer:match(FRAGMENT_ELEMENT_NAME .. "%[(%d+)%]"))
end

return XPointerSelector
