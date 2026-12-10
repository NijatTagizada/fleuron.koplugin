local XPointerSelector = {}

-- A block ::before needs a block element, so a pointer into inline or unknown elements (span, a, Word's "st", ...)
-- is moved up to the nearest known block element.
local BLOCK_ELEMENT_NAMES = {
    article = true, aside = true, blockquote = true, body = true, center = true, div = true, figure = true,
    h1 = true, h2 = true, h3 = true, h4 = true, h5 = true, h6 = true, header = true, li = true, p = true,
    pre = true, section = true, td = true, th = true,
}

local function readElementName(path_step)
    return path_step:match("^([%w_%-]+)")
end

local function convertPathStepToSelector(path_step)
    local element_name, sibling_index = path_step:match("^([%w_%-]+)%[(%d+)%]$")
    if element_name then
        return element_name .. ":nth-of-type(" .. sibling_index .. ")"
    end
    if path_step:match("^[%w_%-]+$") then
        return path_step .. ":nth-of-type(1)"
    end
    return nil
end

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

-- crengine never matches a selector that starts with the root "body >", and draws no ::before on DocFragment
-- itself, so selectors start at "DocFragment:nth-of-type(N)" and a bare fragment targets its inner body.
-- "/body/DocFragment[3]/body/div/h1/text().0" -> "DocFragment:nth-of-type(3) > body:nth-of-type(1) > div:nth-of-type(1) > h1:nth-of-type(1)"
function XPointerSelector.convertToSelector(xpointer)
    if type(xpointer) ~= "string" or xpointer:sub(1, 1) ~= "/" then
        return nil
    end
    local path_steps = splitIntoPathSteps(xpointer)
    if path_steps[1] ~= "body" and path_steps[1] ~= "body[1]" then
        return nil
    end
    while #path_steps > 2 and not BLOCK_ELEMENT_NAMES[readElementName(path_steps[#path_steps]) or ""] do
        table.remove(path_steps)
    end
    local selector_parts = {}
    for step_index = 2, #path_steps do
        local step_selector = convertPathStepToSelector(path_steps[step_index])
        if not step_selector then
            return nil
        end
        table.insert(selector_parts, step_selector)
    end
    if #selector_parts < 1 or not selector_parts[1]:match("^DocFragment") then
        return nil
    end
    if #selector_parts == 1 then
        table.insert(selector_parts, "body")
    end
    return table.concat(selector_parts, " > ")
end

function XPointerSelector.readFragmentIndex(xpointer)
    if type(xpointer) ~= "string" then
        return nil
    end
    return tonumber(xpointer:match("DocFragment%[(%d+)%]"))
end

return XPointerSelector
