-- Draws a border around the page from nine slices of one image, as a view module of ReaderView.
-- ReaderView paints it on every page turn, so the pieces are built once per screen size and kept until free();
-- a page turn only copies them. Building or drawing never raises: a broken image draws nothing.
-- The PNG is saved as gray with alpha, so it decodes to the small gray-and-alpha buffer type the page is copied from.
local RenderImage = require("ui/renderimage")
local Screen = require("device").screen
local Widget = require("ui/widget/widget")
local NineSliceLayout = require("fleuron/core/nine_slice_layout")
local PluginLogger = require("fleuron/core/plugin_logger")
local PluginPaths = require("fleuron/core/plugin_paths")

local BORDER_IMAGE_PATH = PluginPaths.BORDER_FOLDER .. "vf_10.png"
local BORDER_IMAGE_WIDTH, BORDER_IMAGE_HEIGHT = 1100, 2174
local BORDER_INSETS = { left = 200, top = 270, right = 200, bottom = 270 }
local BORDER_EDGE_DEPTHS = { left = 50, top = 45, right = 49, bottom = 43 }

local PageBorder = Widget:extend{}

-- Each drawing: the buffer it copies from and where in it. A corner is copied from the scaled image; an edge,
-- whose length changes, from its own scaled copy.
function PageBorder:buildDrawings(screen_width, screen_height)
    local scaled_width, scaled_height, pieces = NineSliceLayout.listPieces(BORDER_IMAGE_WIDTH, BORDER_IMAGE_HEIGHT,
        BORDER_INSETS, BORDER_EDGE_DEPTHS, screen_width, screen_height)
    self.scaled_image = RenderImage:renderImageFile(BORDER_IMAGE_PATH, false, scaled_width, scaled_height)
    if not self.scaled_image then
        return
    end
    self.drawings = {}
    self.edge_buffers = {}
    for _index, piece in ipairs(pieces) do
        local drawing = { page_x = piece.page_x, page_y = piece.page_y, width = piece.page_width,
            height = piece.page_height }
        if piece.page_width == piece.image_width and piece.page_height == piece.image_height then
            drawing.buffer, drawing.buffer_x, drawing.buffer_y = self.scaled_image, piece.image_x, piece.image_y
        else
            local slice = self.scaled_image:viewport(piece.image_x, piece.image_y, piece.image_width, piece.image_height)
            drawing.buffer = RenderImage:scaleBlitBuffer(slice, piece.page_width, piece.page_height, false)
            drawing.buffer_x, drawing.buffer_y = 0, 0
            table.insert(self.edge_buffers, drawing.buffer)
        end
        table.insert(self.drawings, drawing)
    end
end

function PageBorder:prepare(screen_width, screen_height)
    self:free()
    self.screen_width = screen_width
    self.screen_height = screen_height
    local is_built, error_message = pcall(self.buildDrawings, self, screen_width, screen_height)
    if not is_built then
        PluginLogger.warn("could not build the page border:", error_message)
        self:free()
    end
end

function PageBorder:paintTo(bb, x, y)
    local screen_width, screen_height = Screen:getWidth(), Screen:getHeight()
    if screen_width ~= self.screen_width or screen_height ~= self.screen_height then
        self:prepare(screen_width, screen_height)
    end
    if not self.drawings then
        return
    end
    for _index, drawing in ipairs(self.drawings) do
        bb:pmulalphablitFrom(drawing.buffer, x + drawing.page_x, y + drawing.page_y, drawing.buffer_x, drawing.buffer_y,
            drawing.width, drawing.height)
    end
end

function PageBorder:free()
    for _index, edge_buffer in ipairs(self.edge_buffers or {}) do
        edge_buffer:free()
    end
    if self.scaled_image then
        self.scaled_image:free()
    end
    self.edge_buffers = nil
    self.scaled_image = nil
    self.drawings = nil
end

return PageBorder
