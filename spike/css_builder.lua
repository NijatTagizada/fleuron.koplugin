-- Feasibility spike: builds the test CSS. Not part of the final plugin.
local CssBuilder = {}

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

-- crengine never matches a selector that starts with the root "body >", and draws no ::before on DocFragment
-- itself, so selectors start at "DocFragment:nth-of-type(N)" and a bare fragment targets its inner body.
-- "/body/DocFragment[3]/body/div/h1/text().0" -> "DocFragment:nth-of-type(3) > body:nth-of-type(1) > div:nth-of-type(1) > h1:nth-of-type(1)"
function CssBuilder.convertXPointerToSelector(xpointer)
    if type(xpointer) ~= "string" or xpointer:sub(1, 1) ~= "/" then
        return nil
    end
    local path_steps = {}
    for path_step in xpointer:gmatch("[^/]+") do
        if path_step:match("^text%(") then
            break
        end
        table.insert(path_steps, (path_step:gsub("%.%d+$", "")))
    end
    while #path_steps > 2 and not BLOCK_ELEMENT_NAMES[readElementName(path_steps[#path_steps]) or ""] do
        table.remove(path_steps)
    end
    local selector_parts = {}
    local is_root_step = true
    for _index, path_step in ipairs(path_steps) do
        if is_root_step then
            if path_step ~= "body" and path_step ~= "body[1]" then
                return nil
            end
            is_root_step = false
        else
            local step_selector = convertPathStepToSelector(path_step)
            if not step_selector then
                return nil
            end
            table.insert(selector_parts, step_selector)
        end
    end
    if #selector_parts < 1 or not selector_parts[1]:match("^DocFragment") then
        return nil
    end
    if #selector_parts == 1 then
        table.insert(selector_parts, "body")
    end
    return table.concat(selector_parts, " > ")
end

function CssBuilder.readFragmentIndex(xpointer)
    return type(xpointer) == "string" and xpointer:match("DocFragment%[(%d+)%]") or nil
end

-- resolveHeadingXPointer(xpointer) may move a chapter pointer to the chapter's first visible word.
function CssBuilder.buildChapterSelectors(toc_entries, resolveHeadingXPointer)
    local chapter_selectors = {}
    local seen_selectors = {}
    for _index, toc_entry in ipairs(toc_entries or {}) do
        local target_xpointer = toc_entry.xpointer
        local has_text_in_fragment = true
        if resolveHeadingXPointer and target_xpointer then
            local heading_xpointer = resolveHeadingXPointer(target_xpointer)
            if heading_xpointer then
                if CssBuilder.readFragmentIndex(heading_xpointer) == CssBuilder.readFragmentIndex(target_xpointer) then
                    target_xpointer = heading_xpointer
                else
                    -- The first word lies in a later file: this entry is an image-only page such as a cover.
                    has_text_in_fragment = false
                end
            end
        end
        local selector = has_text_in_fragment and CssBuilder.convertXPointerToSelector(target_xpointer) or nil
        if selector and not seen_selectors[selector] then
            seen_selectors[selector] = true
            table.insert(chapter_selectors, selector)
        end
    end
    return chapter_selectors
end

local NO_BREAK_SPACE = "\194\160"

-- The ornament box holds one line (a no-break space) whose line-height gives the ornament height:
-- crengine never splits a single line across pages, while an empty box with a height can be split.
local function buildImageDeclarations(image, height_in_em)
    local mime_type = image.format == "svg" and "image/svg+xml" or "image/png"
    return string.format(
        'content: "' .. NO_BREAK_SPACE .. '"; display: block; line-height: %sem; page-break-inside: avoid; '
        .. 'background-image: url("data:%s;base64,%s"); background-repeat: no-repeat; '
        .. "background-position: center center; background-size: contain;",
        height_in_em, mime_type, image.base64_data)
end

local function findImage(images, role, format)
    for _index, image in ipairs(images) do
        if image.role == role and image.format == format then
            return image
        end
    end
    return nil
end

-- options: images, image_format ("png"|"svg"), chapter_selectors (list), use_heading_fallback (bool)
function CssBuilder.buildTestCss(options)
    local css_rules = {}
    local headpiece_image = findImage(options.images, "headpiece", options.image_format)
    local tailpiece_image = findImage(options.images, "tailpiece", options.image_format)

    local headpiece_targets = {}
    for _index, selector in ipairs(options.chapter_selectors or {}) do
        table.insert(headpiece_targets, selector .. "::before")
    end
    if options.use_heading_fallback then
        table.insert(headpiece_targets, "h1::before")
        table.insert(headpiece_targets, "h2::before")
    end
    if headpiece_image and #headpiece_targets > 0 then
        table.insert(css_rules, table.concat(headpiece_targets, ",\n") .. " {\n    "
            .. buildImageDeclarations(headpiece_image, "3") .. " margin: 0 0 0.8em 0; page-break-after: avoid;\n}")
    end
    if tailpiece_image then
        local tailpiece_targets = {}
        local seen_fragments = {}
        for _index, selector in ipairs(options.chapter_selectors or {}) do
            local fragment_index = selector:match("^DocFragment:nth%-of%-type%((%d+)%)")
            if fragment_index and not seen_fragments[fragment_index] then
                seen_fragments[fragment_index] = true
                table.insert(tailpiece_targets, "DocFragment:nth-of-type(" .. fragment_index .. ") > body > *:last-child::after")
            end
        end
        if options.use_heading_fallback then
            table.insert(tailpiece_targets, "DocFragment > body > *:last-child::after")
        end
        if #tailpiece_targets > 0 then
            table.insert(css_rules, table.concat(tailpiece_targets, ",\n") .. " {\n    "
                .. buildImageDeclarations(tailpiece_image, "2.2") .. " margin: 1em 0 0 0; page-break-before: avoid;\n}")
        end
    end
    return table.concat(css_rules, "\n")
end

return CssBuilder
