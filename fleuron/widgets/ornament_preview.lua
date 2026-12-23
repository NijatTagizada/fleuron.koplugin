-- A small book page showing how the ornaments will look, drawn from the settings alone: the book is not re-rendered.
-- It is as high as given and takes a page's width from that, at most max_width. A chapter page is drawn on it:
-- headpiece, title, text as gray lines filling the space that is left, tailpiece. The page is PAGE_WIDTH_IN_EM wide,
-- less than a real one, so the ornaments are large enough to see; a wide ornament is cut down to the page's width
-- sooner than in the book. When everything would not fit the height, all of it is drawn smaller.
-- ornament_settings: { headpiece = {...}, tailpiece = {...}, frame = {...} }, the first two with ornament_id,
-- height_in_em, space_above_in_em, space_below_in_em (and position for the headpiece), all present and inside
-- OrnamentLimits, the frame from FrameLimits.clampFrame; a missing one is not drawn. A page with a frame has wider
-- margins.
local Blitbuffer = require("ffi/blitbuffer")
local CenterContainer = require("ui/widget/container/centercontainer")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local LineWidget = require("ui/widget/linewidget")
local OverlapGroup = require("ui/widget/overlapgroup")
local Screen = require("device").screen
local TextWidget = require("ui/widget/textwidget")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local HeadpiecePosition = require("fleuron/core/headpiece_position")
local LayoutMath = require("fleuron/core/layout_math")
local OrnamentCatalog = require("fleuron/core/ornament_catalog")
local OrnamentRole = require("fleuron/core/ornament_role")
local UiMetrics = require("fleuron/screens/ui_metrics")
local FramedPage = require("fleuron/widgets/framed_page")
local OrnamentImage = require("fleuron/widgets/ornament_image")
local _ = require("fleuron_i18n").gettext

local OrnamentPreview = WidgetContainer:extend{
    max_width = nil,
    height = nil,
    ornament_settings = nil,
}

local PAGE_WIDTH_TO_HEIGHT_RATIO = 0.75
local PAGE_WIDTH_IN_EM = 16
local FRAMED_MARGIN_RATIO = 0.12
local TITLE_SIZE_IN_EM = 1.3
local TEXT_LINE_THICKNESS_IN_EM = 0.4
local TEXT_LINE_PITCH_IN_EM = 1.5

-- The page is centered in the given height, which the preview always keeps.
function OrnamentPreview:init()
    local page_width, page_height = self:measurePage()
    self.dimen = Geom:new{ w = page_width, h = self.height }
    local page_margin = UiMetrics.BORDER + self:findPageMargin(page_width)
    self.inner_width = page_width - 2 * page_margin
    self.free_height = page_height - 2 * page_margin
    self.page = VerticalGroup:new{ align = "center" }
    self.em = self:findFittingEm()
    self:buildPage()
    self[1] = CenterContainer:new{
        dimen = self.dimen,
        OverlapGroup:new{
            dimen = Geom:new{ w = page_width, h = page_height },
            FramedPage:new{
                width = page_width,
                height = page_height,
                has_border = true,
                frame_settings = self.ornament_settings.frame,
            },
            FrameContainer:new{ bordersize = 0, padding = page_margin, self.page },
        },
    }
end

-- A page with a frame has the screen's shape, because the frame goes around the whole screen.
function OrnamentPreview:measurePage()
    if self.ornament_settings.frame then
        return LayoutMath.fitShape(Screen:getWidth(), Screen:getHeight(), self.max_width, self.height)
    end
    return math.min(self.max_width, math.floor(self.height * PAGE_WIDTH_TO_HEIGHT_RATIO)), self.height
end

-- With a frame the content starts further in than the frame, whose own margins are in percent of the page.
function OrnamentPreview:findPageMargin(width)
    local frame_settings = self.ornament_settings.frame
    if not frame_settings then
        return UiMetrics.CONTENT_PADDING
    end
    local margin_percents = frame_settings.margin_percents
    local widest_percent = math.max(margin_percents.left, margin_percents.top, margin_percents.right,
        margin_percents.bottom)
    return math.floor(width * (FRAMED_MARGIN_RATIO + widest_percent / 100))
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

function OrnamentPreview:readHeadpiecePosition()
    return (self.ornament_settings[OrnamentRole.HEADPIECE] or {}).position
end

-- How many times the role's ornament is drawn: a headpiece both above and below the title counts twice.
function OrnamentPreview:countShownCopies(role)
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

-- The em for the page's width, or a smaller one with which the ornaments, the title and one text line fit its height.
function OrnamentPreview:findFittingEm()
    local needed_in_em = TITLE_SIZE_IN_EM + 2 * TEXT_LINE_PITCH_IN_EM
    for _index, role in ipairs(OrnamentRole.ALL) do
        needed_in_em = needed_in_em + self:countShownCopies(role) * self:measureOrnamentInEm(role)
    end
    return math.max(1, math.floor(math.min(self.inner_width / PAGE_WIDTH_IN_EM, self.free_height / needed_in_em)))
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
    local font_size_per_pixel = 100 / Screen:scaleBySize(100)
    local title_widget = TextWidget:new{
        text = _("Chapter III"),
        face = UiMetrics.getFace(math.floor(TITLE_SIZE_IN_EM * self.em * font_size_per_pixel)),
        bold = true,
        max_width = self.inner_width,
    }
    self:addToPage(title_widget, title_widget:getSize().h)
    self:addSpace(TEXT_LINE_PITCH_IN_EM - TEXT_LINE_THICKNESS_IN_EM)
end

-- Fills the free height with text lines, leaving room for the tailpiece after them.
function OrnamentPreview:addTextLines()
    local tailpiece_height = math.floor(self:measureOrnamentInEm(OrnamentRole.TAILPIECE) * self.em)
    local line_thickness = math.max(1, math.floor(TEXT_LINE_THICKNESS_IN_EM * self.em))
    local line_pitch = math.floor(TEXT_LINE_PITCH_IN_EM * self.em)
    local line_count = math.floor((self.free_height - tailpiece_height) / line_pitch)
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
    if HeadpiecePosition.isAbove(headpiece_position) then
        self:addOrnament(OrnamentRole.HEADPIECE)
    end
    self:addTitle()
    if HeadpiecePosition.isBelow(headpiece_position) then
        self:addOrnament(OrnamentRole.HEADPIECE)
    end
    self:addTextLines()
    self:addOrnament(OrnamentRole.TAILPIECE)
end

return OrnamentPreview
