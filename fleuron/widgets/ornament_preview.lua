-- A small page showing how the ornaments will look, drawn from the settings alone: the book is not re-rendered.
-- Without focus_role it shows a chapter page (headpiece, title, text, tailpiece); with an OrnamentRole it shows
-- only that ornament's place, larger. Text is drawn as gray lines filling the space that is left; when the
-- ornaments and title would not fit, the whole page is drawn smaller.
-- ornament_settings: { headpiece = {...}, tailpiece = {...} }, each with ornament_id, height_in_em,
-- space_above_in_em, space_below_in_em (and position for the headpiece), all present and inside OrnamentLimits;
-- a missing ornament is not drawn.
local Blitbuffer = require("ffi/blitbuffer")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local LeftContainer = require("ui/widget/container/leftcontainer")
local LineWidget = require("ui/widget/linewidget")
local Screen = require("device").screen
local TextWidget = require("ui/widget/textwidget")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local HeadpiecePosition = require("fleuron/core/headpiece_position")
local OrnamentCatalog = require("fleuron/core/ornament_catalog")
local OrnamentRole = require("fleuron/core/ornament_role")
local UiMetrics = require("fleuron/screens/ui_metrics")
local OrnamentImage = require("fleuron/widgets/ornament_image")
local _ = require("fleuron_i18n").gettext

local OrnamentPreview = WidgetContainer:extend{
    width = nil,
    height = nil,
    ornament_settings = nil,
    focus_role = nil,
}

local TITLE_SIZE_IN_EM = 1.3
local TEXT_LINE_THICKNESS_IN_EM = 0.4
local TEXT_LINE_PITCH_IN_EM = 1.5

-- The fixed dimen keeps the given size: FrameContainer reports only its content's height, not its own.
function OrnamentPreview:init()
    self.dimen = Geom:new{ w = self.width, h = self.height }
    self.font_size = self.focus_role and UiMetrics.FOCUSED_PREVIEW_FONT_SIZE or UiMetrics.PREVIEW_FONT_SIZE
    self.em = Screen:scaleBySize(self.font_size)
    local frame_inset = UiMetrics.BORDER + UiMetrics.CONTENT_PADDING
    self.inner_width = self.width - 2 * frame_inset
    local label_widget = TextWidget:new{
        text = _("Preview"),
        face = UiMetrics.getFace(UiMetrics.LABEL_FONT_SIZE),
        bold = true,
        max_width = self.inner_width,
    }
    local label_height = label_widget:getSize().h
    self.page = VerticalGroup:new{ align = "center" }
    self.free_height = self.height - 2 * frame_inset - label_height
    self:fitEmToHeight()
    self:buildPage()
    self[1] = FrameContainer:new{
        width = self.width,
        height = self.height,
        bordersize = UiMetrics.BORDER,
        radius = UiMetrics.CORNER_RADIUS,
        padding = UiMetrics.CONTENT_PADDING,
        VerticalGroup:new{
            LeftContainer:new{ dimen = Geom:new{ w = self.inner_width, h = label_height }, label_widget },
            self.page,
        },
    }
end

function OrnamentPreview:addToPage(widget, widget_height)
    table.insert(self.page, widget)
    self.free_height = self.free_height - widget_height
end

function OrnamentPreview:measureOrnamentInEm(role)
    local ornament_style = self.ornament_settings[role]
    if not ornament_style then
        return 0
    end
    return ornament_style.space_above_in_em + ornament_style.height_in_em + ornament_style.space_below_in_em
end

function OrnamentPreview:isRoleShown(role)
    return self.focus_role == nil or self.focus_role == role
end

function OrnamentPreview:readHeadpiecePosition()
    return (self.ornament_settings[OrnamentRole.HEADPIECE] or {}).position
end

-- How many times the role's ornament is drawn: a headpiece both above and below the title counts twice.
function OrnamentPreview:countShownCopies(role)
    if not self:isRoleShown(role) then
        return 0
    end
    if role ~= OrnamentRole.HEADPIECE then
        return 1
    end
    local headpiece_position = self:readHeadpiecePosition()
    local copy_count = 0
    if HeadpiecePosition.isAbove(headpiece_position) then
        copy_count = copy_count + 1
    end
    if HeadpiecePosition.isBelow(headpiece_position) then
        copy_count = copy_count + 1
    end
    return copy_count
end

-- Shrinks the page scale until the shown ornaments, the title and one text line fit in the free height.
function OrnamentPreview:fitEmToHeight()
    local needed_in_em = TITLE_SIZE_IN_EM + 2 * TEXT_LINE_PITCH_IN_EM
    for _index, role in ipairs(OrnamentRole.ALL) do
        needed_in_em = needed_in_em + self:countShownCopies(role) * self:measureOrnamentInEm(role)
    end
    local fitting_em = math.max(1, math.floor(self.free_height / needed_in_em))
    if fitting_em < self.em then
        self.font_size = self.font_size * fitting_em / self.em
        self.em = fitting_em
    end
end

function OrnamentPreview:addSpace(space_in_em)
    local space_height = math.floor(space_in_em * self.em)
    self:addToPage(VerticalSpan:new{ width = space_height }, space_height)
end

function OrnamentPreview:addOrnament(role)
    local ornament_style = self.ornament_settings[role]
    if not ornament_style then
        return
    end
    self:addSpace(ornament_style.space_above_in_em)
    local image_height = math.floor(ornament_style.height_in_em * self.em)
    self:addToPage(OrnamentImage:new{
        image_path = OrnamentCatalog.findImagePath(ornament_style.ornament_id),
        width = self.inner_width,
        height = image_height,
    }, image_height)
    self:addSpace(ornament_style.space_below_in_em)
end

function OrnamentPreview:addTitle()
    local title_widget = TextWidget:new{
        text = _("Chapter III"),
        face = UiMetrics.getFace(math.floor(self.font_size * TITLE_SIZE_IN_EM)),
        bold = true,
        max_width = self.inner_width,
    }
    self:addToPage(title_widget, title_widget:getSize().h)
    self:addSpace(TEXT_LINE_PITCH_IN_EM - TEXT_LINE_THICKNESS_IN_EM)
end

-- Fills the free height with text lines, leaving reserved_height for what comes after them.
function OrnamentPreview:addTextLines(reserved_height)
    local line_thickness = math.max(1, math.floor(TEXT_LINE_THICKNESS_IN_EM * self.em))
    local line_pitch = math.floor(TEXT_LINE_PITCH_IN_EM * self.em)
    local line_count = math.floor((self.free_height - reserved_height) / line_pitch)
    for _line_index = 1, line_count do
        self:addToPage(VerticalGroup:new{
            LineWidget:new{
                dimen = Geom:new{ w = self.inner_width, h = line_thickness },
                background = Blitbuffer.COLOR_LIGHT_GRAY,
            },
            VerticalSpan:new{ width = line_pitch - line_thickness },
        }, line_pitch)
    end
end

function OrnamentPreview:buildPage()
    local headpiece_position = self:readHeadpiecePosition()
    if self:isRoleShown(OrnamentRole.HEADPIECE) then
        if HeadpiecePosition.isAbove(headpiece_position) then
            self:addOrnament(OrnamentRole.HEADPIECE)
        end
        self:addTitle()
        if HeadpiecePosition.isBelow(headpiece_position) then
            self:addOrnament(OrnamentRole.HEADPIECE)
        end
    end
    if self:isRoleShown(OrnamentRole.TAILPIECE) then
        self:addTextLines(math.floor(self:measureOrnamentInEm(OrnamentRole.TAILPIECE) * self.em))
        self:addOrnament(OrnamentRole.TAILPIECE)
    else
        self:addTextLines(0)
    end
end

return OrnamentPreview
