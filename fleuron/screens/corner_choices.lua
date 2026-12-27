-- What stands beside the preview in both tabs of the Corners window, as a PreviewGridTab method: the four corners,
-- each with its ornament's name. The tab's focus_role is the chosen corner.
local CornerCatalog = require("fleuron/core/corner_catalog")
local CornerLayout = require("fleuron/core/corner_layout")
local _ = require("fleuron_i18n").gettext

local CornerChoices = {}

local POSITION_TEXTS = {
    top_left = _("Top left"),
    top_right = _("Top right"),
    bottom_left = _("Bottom left"),
    bottom_right = _("Bottom right"),
}

function CornerChoices.buildChoices(tab)
    local corners = tab.draft:getOrnamentSettings().corners or {}
    local choices = {}
    for _index, position in ipairs(CornerLayout.POSITIONS) do
        local corner = corners[position.id]
        table.insert(choices, {
            title = POSITION_TEXTS[position.id],
            detail = corner and CornerCatalog.findDisplayName(corner.corner_id),
            is_selected = position.id == tab.focus_role,
            callback = function() tab:chooseRole(position.id) end,
        })
    end
    return choices
end

return CornerChoices
