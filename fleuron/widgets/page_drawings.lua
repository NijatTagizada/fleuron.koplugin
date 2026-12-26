-- Images drawn on a page of width x height: built once and kept until free(), so painting only copies them.
-- Building never raises: when it fails, nothing is drawn. A subclass has buildDrawings(), which calls addDrawing().
local Widget = require("ui/widget/widget")
local PluginLogger = require("fleuron/core/plugin_logger")

local PageDrawings = Widget:extend{
    width = nil,
    height = nil,
}

function PageDrawings:init()
    self.drawings = {}
    local is_built, error_message = pcall(self.buildDrawings, self)
    if not is_built then
        PluginLogger.warn("could not build the page's images:", error_message)
        self:free()
    end
end

-- The buffer is freed with the page's drawings.
function PageDrawings:addDrawing(buffer, page_x, page_y)
    table.insert(self.drawings, { buffer = buffer, page_x = page_x, page_y = page_y })
end

function PageDrawings:paintTo(blitbuffer, left, top)
    for _index, drawing in ipairs(self.drawings) do
        blitbuffer:pmulalphablitFrom(drawing.buffer, left + drawing.page_x, top + drawing.page_y)
    end
end

function PageDrawings:free()
    for _index, drawing in ipairs(self.drawings) do
        drawing.buffer:free()
    end
    self.drawings = {}
end

return PageDrawings
