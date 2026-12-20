-- The Gallery tab: pick the ornament for the headpiece or the tailpiece, with a preview of the page.
-- A tap on the chosen ornament takes it out of the role. A tap changes only the draft and this tab; browsing never
-- re-renders the book. Without the preview the cards are taller.
-- A button on the page buttons' line shows one category of ornaments; the chosen ornament stays chosen when its
-- category is not shown.
local UIManager = require("ui/uimanager")
local GalleryCards = require("fleuron/screens/gallery_cards")
local LayoutMath = require("fleuron/core/layout_math")
local OrnamentCategories = require("fleuron/core/ornament_categories")
local OrnamentRole = require("fleuron/core/ornament_role")
local UiMetrics = require("fleuron/screens/ui_metrics")
local UiTexts = require("fleuron/screens/ui_texts")
local ControlButton = require("fleuron/widgets/control_button")
local PopupDialog = require("fleuron/widgets/popup_dialog")
local PreviewGridTab = require("fleuron/widgets/preview_grid_tab")
local _ = require("fleuron_i18n").gettext

local GalleryTab = PreviewGridTab:extend{
    minimum_column_width = UiMetrics.MINIMUM_TILE_WIDTH,
    focus_role = OrnamentRole.HEADPIECE,
    category_id = nil,
    on_category_change = nil,
}

-- The category button takes one of these parts, the page buttons the others.
local TOP_LINE_PART_COUNT = 3
local CATEGORY_COLUMN_COUNT = 2
local DROPDOWN_MARK = " ▾"

function GalleryTab:init()
    if not self.is_preview_shown then
        self.row_height = UiMetrics.LARGE_TILE_HEIGHT
    end
    PreviewGridTab.init(self)
end

function GalleryTab:buildHeading()
    return ControlButton:new{
        text = OrnamentCategories.findText(self.category_id) .. DROPDOWN_MARK,
        width = LayoutMath.splitWidth(self.inner_width, TOP_LINE_PART_COUNT, UiMetrics.GAP)[1],
        -- KOReader's Button adds its border around the given height.
        height = UiMetrics.TOUCH_TARGET_HEIGHT - 2 * UiMetrics.BORDER,
        radius = UiMetrics.BUTTON_RADIUS,
        text_font_bold = true,
        show_parent = self.show_parent,
        callback = function() self:showCategoryDialog() end,
    }
end

function GalleryTab:buildItems()
    local role_ornament = self.draft:getOrnamentSettings()[self.focus_role]
    return GalleryCards.buildCards(OrnamentCategories.listOrnamentIds(self.category_id),
        role_ornament and role_ornament.ornament_id,
        function(ornament_id) self:toggleOrnament(ornament_id) end)
end

function GalleryTab:toggleOrnament(ornament_id)
    self.draft:toggleOrnament(self.focus_role, ornament_id)
    self:redraw()
end

-- The categories in rows of CATEGORY_COLUMN_COUNT, so the list fits a landscape screen too.
function GalleryTab:showCategoryDialog()
    local button_rows = {}
    for category_index, category in ipairs(OrnamentCategories.listCategories()) do
        if (category_index - 1) % CATEGORY_COLUMN_COUNT == 0 then
            table.insert(button_rows, {})
        end
        table.insert(button_rows[#button_rows], {
            text = (category.id == self.category_id and UiTexts.CHECK_MARK or "") .. category.text,
            callback = function() self:chooseCategory(category.id) end,
        })
    end
    UIManager:show(PopupDialog:new{ title = _("Category"), button_rows = button_rows })
end

-- Opens on the page with the chosen ornament when the category has it.
function GalleryTab:chooseCategory(category_id)
    self.category_id = category_id
    self.page_number = nil
    self.on_category_change(category_id)
    self:redraw()
end

return GalleryTab
