-- Draws a frame around the page from the pieces of one image, as a view module of ReaderView.
-- ReaderView paints it on every page turn, so the pieces are built once per screen size and kept until free();
-- a page turn only copies them. Building or drawing never raises: a broken image draws nothing.
-- The PNG is saved as gray with alpha, so it decodes to the small gray-and-alpha buffer type the page is copied from.
local Blitbuffer = require("ffi/blitbuffer")
local RenderImage = require("ui/renderimage")
local Screen = require("device").screen
local Widget = require("ui/widget/widget")
local NineSliceLayout = require("fleuron/core/nine_slice_layout")
local PluginLogger = require("fleuron/core/plugin_logger")
local PluginPaths = require("fleuron/core/plugin_paths")

local FRAME_IMAGE_PATH = PluginPaths.FRAME_FOLDER .. "rf_19.png"
local FRAME = {
    image_width = 2540,
    image_height = 1100,
    scale = 0.24,
    corners = {
        top_left = { width = 224, height = 224 },
        top_right = { width = 329, height = 224 },
        bottom_left = { width = 224, height = 327 },
        bottom_right = { width = 327, height = 327 },
    },
    edge_depths = { left = 193, top = 191, right = 189, bottom = 195 },
    motif_counts = { left = 3, top = 11, right = 3, bottom = 11 },
}
local FRAME_SETTINGS = {
    size_percent = 60,
    margin_percents = { left = 0, top = 0, right = 0, bottom = 0 },
}

local PageFrame = Widget:extend{}

-- Every tile is scaled straight from the full-size image, so nothing is resized twice and blurred.
local function drawTiles(buffer, image, tiles)
    for _index, tile in ipairs(tiles) do
        local image_part = image:viewport(tile.image_x, tile.image_y, tile.image_width, tile.image_height)
        local scaled_part = RenderImage:scaleBlitBuffer(image_part, tile.width, tile.height, false)
        buffer:blitFrom(scaled_part, tile.x, tile.y)
        scaled_part:free()
    end
end

function PageFrame:buildDrawings(screen_width, screen_height)
    local image = RenderImage:renderImageFile(FRAME_IMAGE_PATH)
    if not image then
        return
    end
    self.drawings = {}
    for _index, piece in ipairs(NineSliceLayout.listPieces(FRAME, FRAME_SETTINGS, screen_width, screen_height)) do
        local buffer = Blitbuffer.new(piece.width, piece.height, image:getType())
        table.insert(self.drawings, { buffer = buffer, page_x = piece.page_x, page_y = piece.page_y })
        drawTiles(buffer, image, piece.tiles)
    end
    image:free()
end

function PageFrame:prepare(screen_width, screen_height)
    self:free()
    self.screen_width = screen_width
    self.screen_height = screen_height
    local is_built, error_message = pcall(self.buildDrawings, self, screen_width, screen_height)
    if not is_built then
        PluginLogger.warn("could not build the page frame:", error_message)
        self:free()
    end
end

function PageFrame:paintTo(bb, x, y)
    local screen_width, screen_height = Screen:getWidth(), Screen:getHeight()
    if screen_width ~= self.screen_width or screen_height ~= self.screen_height then
        self:prepare(screen_width, screen_height)
    end
    for _index, drawing in ipairs(self.drawings or {}) do
        bb:pmulalphablitFrom(drawing.buffer, x + drawing.page_x, y + drawing.page_y)
    end
end

function PageFrame:free()
    for _index, drawing in ipairs(self.drawings or {}) do
        drawing.buffer:free()
    end
    self.drawings = nil
end

return PageFrame
