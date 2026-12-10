-- Builds the ornament CSS: a headpiece at each chapter start and a tailpiece at the end of each chapter file.
--
-- Input:
--   chapters:  list of { start_selector, fragment_index } from ChapterLocator
--   headpiece: { png_base64, height_in_em, space_above_in_em, space_below_in_em, position = "above"|"below"|"both" }
--   tailpiece: { png_base64, height_in_em, space_above_in_em, space_below_in_em }
--
-- Each ornament becomes one rule listing all its targets, so its PNG is embedded only once.
-- The ornament box holds a single line (a no-break space) whose line-height gives the ornament height:
-- crengine never splits a single line across pages, while an empty box with a height can be split.
local CssBuilder = {}

local NO_BREAK_SPACE = "\194\160"
local WHOLE_FRAGMENT_SUFFIX = " > body"

local function isWholeFragmentSelector(selector)
    return selector:sub(-#WHOLE_FRAGMENT_SUFFIX) == WHOLE_FRAGMENT_SUFFIX
end

local function buildOrnamentDeclarations(ornament_style, keep_with_declaration)
    return string.format(
        'content: "%s"; display: block; line-height: %sem; page-break-inside: avoid; %s '
        .. 'margin: %sem 0 %sem 0; '
        .. 'background-image: url("data:image/png;base64,%s"); background-repeat: no-repeat; '
        .. "background-position: center center; background-size: contain;",
        NO_BREAK_SPACE, tostring(ornament_style.height_in_em), keep_with_declaration,
        tostring(tonumber(ornament_style.space_above_in_em) or 0), tostring(tonumber(ornament_style.space_below_in_em) or 0),
        ornament_style.png_base64)
end

-- Missing image or height would break the reader's style code, so such an ornament is skipped.
local function isUsableOrnament(ornament_style)
    return type(ornament_style) == "table" and type(ornament_style.png_base64) == "string"
        and type(ornament_style.height_in_em) == "number"
end

local function buildRule(target_selectors, declarations)
    return table.concat(target_selectors, ",\n") .. " {\n    " .. declarations .. "\n}"
end

-- A whole-file start's ::after is the end of the file, so "below" goes above it instead.
local function collectHeadpieceTargets(chapters, position)
    local before_targets = {}
    local after_targets = {}
    local is_above = position == "above" or position == "both"
    local is_below = position == "below" or position == "both"
    for _index, chapter in ipairs(chapters) do
        local selector = chapter.start_selector
        if is_above or (is_below and isWholeFragmentSelector(selector)) then
            table.insert(before_targets, selector .. "::before")
        end
        if is_below and not isWholeFragmentSelector(selector) then
            table.insert(after_targets, selector .. "::after")
        end
    end
    return before_targets, after_targets
end

-- One target per chapter file, after its last element.
local function collectTailpieceTargets(chapters)
    local targets = {}
    local seen_fragment_indexes = {}
    for _index, chapter in ipairs(chapters) do
        local fragment_index = chapter.fragment_index
        if fragment_index and not seen_fragment_indexes[fragment_index] then
            seen_fragment_indexes[fragment_index] = true
            table.insert(targets, "DocFragment:nth-of-type(" .. fragment_index .. ") > body > *:last-child::after")
        end
    end
    return targets
end

-- Returns the CSS text, or "" when there is nothing to decorate.
function CssBuilder.buildCss(options)
    local chapters = options.chapters or {}
    local css_rules = {}
    local headpiece = options.headpiece
    if isUsableOrnament(headpiece) then
        local before_targets, after_targets = collectHeadpieceTargets(chapters, headpiece.position or "above")
        if #before_targets > 0 then
            table.insert(css_rules, buildRule(before_targets,
                buildOrnamentDeclarations(headpiece, "page-break-after: avoid;")))
        end
        if #after_targets > 0 then
            table.insert(css_rules, buildRule(after_targets,
                buildOrnamentDeclarations(headpiece, "page-break-before: avoid;")))
        end
    end
    local tailpiece = options.tailpiece
    if isUsableOrnament(tailpiece) then
        local tailpiece_targets = collectTailpieceTargets(chapters)
        if #tailpiece_targets > 0 then
            table.insert(css_rules, buildRule(tailpiece_targets,
                buildOrnamentDeclarations(tailpiece, "page-break-before: avoid;")))
        end
    end
    return table.concat(css_rules, "\n")
end

return CssBuilder
