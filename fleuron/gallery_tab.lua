-- The Gallery tab: pick the ornament for the headpiece or the tailpiece from all ornaments, with a preview of that
-- ornament's place. A tap changes only the draft and this tab; browsing never re-renders the book.
local TextWidget = require("ui/widget/textwidget")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local GalleryCards = require("fleuron/gallery_cards")
local OrnamentCatalog = require("fleuron/ornament_catalog")
local OrnamentRole = require("fleuron/ornament_role")
local UiMetrics = require("fleuron/ui_metrics")
local ChoiceRow = require("fleuron/widgets/choice_row")
local PreviewGridTab = require("fleuron/widgets/preview_grid_tab")
local _ = require("fleuron_i18n").gettext
local T = require("ffi/util").template

local GalleryTab = PreviewGridTab:extend{
    column_count = 4,
    focus_role = OrnamentRole.HEADPIECE,
    on_role_change = nil,
}

local ROLE_TEXTS = {
    [OrnamentRole.HEADPIECE] = _("Headpiece"),
    [OrnamentRole.TAILPIECE] = _("Tailpiece"),
}

function GalleryTab:buildHeader()
    local role_texts = {}
    local selected_index = 1
    for role_index, role in ipairs(OrnamentRole.ALL) do
        role_texts[role_index] = ROLE_TEXTS[role]
        if role == self.focus_role then
            selected_index = role_index
        end
    end
    return VerticalGroup:new{
        align = "left",
        ChoiceRow:new{
            width = self.inner_width,
            choice_texts = role_texts,
            selected_index = selected_index,
            style = ChoiceRow.STYLE.SEGMENTED,
            on_choose = function(choice_index) self:chooseRole(OrnamentRole.ALL[choice_index]) end,
            show_parent = self.show_parent,
        },
        VerticalSpan:new{ width = UiMetrics.GAP },
        TextWidget:new{
            text = T(_("Ornaments · %1"), #OrnamentCatalog.listOrnamentIds()),
            face = UiMetrics.getFace(UiMetrics.LABEL_FONT_SIZE),
            bold = true,
            max_width = self.inner_width,
        },
    }
end

function GalleryTab:buildCards()
    local role_ornament = self.draft:getOrnamentSettings()[self.focus_role]
    return GalleryCards.buildCards(OrnamentCatalog.listOrnamentIds(), role_ornament and role_ornament.ornament_id,
        function(ornament_id) self:chooseOrnament(ornament_id) end)
end

function GalleryTab:chooseOrnament(ornament_id)
    self.draft:chooseOrnament(self.focus_role, ornament_id)
    self:redraw()
end

-- The other role opens on the page with its own ornament.
function GalleryTab:chooseRole(role)
    self.focus_role = role
    self.page_number = nil
    self.on_role_change(role)
    self:redraw()
end

return GalleryTab
