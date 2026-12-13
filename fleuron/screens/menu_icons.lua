-- Draws Fleuron's icons in KOReader's menus: a row whose item has ICON_FIELD (an icon file name in
-- fleuron/icons/, without ".svg") gets that icon in its empty checkmark slot, left of the text.
-- Menu rows have no icon field and TouchMenuItem is local to touchmenu.lua, so TouchMenu:updateItems()
-- is wrapped once and the rows are changed right after it builds them.
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local IconWidget = require("ui/widget/iconwidget")
local OverlapGroup = require("ui/widget/overlapgroup")
local TextWidget = require("ui/widget/textwidget")
local TouchMenu = require("ui/widget/touchmenu")
local PluginLogger = require("fleuron/core/plugin_logger")
local PluginPaths = require("fleuron/core/plugin_paths")
local UiMetrics = require("fleuron/screens/ui_metrics")

local MenuIcons = {
    ICON_FIELD = "fleuron_icon",
}

local ICON_TO_TEXT_HEIGHT_RATIO = 0.7
local CAP_HEIGHT_TO_FONT_SIZE_RATIO = 0.72

local is_installed = false

-- The icon filling a slot_width wide slot, ending a gap before the row's text. The icon is centered on the
-- middle of the capital letters: centered on the whole line it would sit high, as the line also holds the
-- room below the baseline.
local function buildIcon(icon_name, face, slot_width)
    local probe = TextWidget:new{ text = "A", face = face }
    local text_height, baseline = probe:getSize().h, probe:getBaseline()
    probe:free()
    local icon_size = math.min(math.floor(text_height * ICON_TO_TEXT_HEIGHT_RATIO), slot_width - UiMetrics.MENU_ICON_GAP)
    local icon_top = math.floor(baseline - face.size * CAP_HEIGHT_TO_FONT_SIZE_RATIO / 2 - icon_size / 2 + 0.5)
    local icon = IconWidget:new{
        file = PluginPaths.ICON_FOLDER .. icon_name .. ".svg",
        width = icon_size,
        height = icon_size,
        alpha = true,
        overlap_offset = { 0, math.max(0, math.min(text_height - icon_size, icon_top)) },
    }
    return HorizontalGroup:new{
        align = "center",
        HorizontalSpan:new{ width = slot_width - icon_size - UiMetrics.MENU_ICON_GAP },
        OverlapGroup:new{ dimen = Geom:new{ w = icon_size, h = text_height }, icon },
        HorizontalSpan:new{ width = UiMetrics.MENU_ICON_GAP },
    }
end

local function drawRowIcons(menu)
    for _index, row in ipairs(menu.item_group) do
        local icon_name = row.item and row.item[MenuIcons.ICON_FIELD]
        -- item_frame > HorizontalGroup > CenterContainer (the checkmark slot) > checkmark
        local slot = icon_name and row.item_frame and row.item_frame[1] and row.item_frame[1][1]
        if slot and slot[1] and slot.dimen then
            local is_built, icon_or_error = pcall(buildIcon, icon_name, row.face, slot.dimen.w)
            if is_built then
                slot[1]:free()
                slot[1] = icon_or_error
            else
                PluginLogger.warn("menu icon failed:", icon_name, icon_or_error)
            end
        end
    end
end

function MenuIcons.install()
    if is_installed then
        return
    end
    is_installed = true
    local updateItems = TouchMenu.updateItems
    TouchMenu.updateItems = function(menu, ...)
        local result = updateItems(menu, ...)
        drawRowIcons(menu)
        return result
    end
end

return MenuIcons
