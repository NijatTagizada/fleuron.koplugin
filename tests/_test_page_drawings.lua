-- Usage: cd into the plugin dir, then `lua tests/_test_page_drawings.lua`.
local function stubWidgetClass()
    local widget_class = {}
    widget_class.__index = widget_class
    function widget_class:extend(fields)
        fields = fields or {}
        fields.__index = fields
        return setmetatable(fields, { __index = self })
    end
    function widget_class:new(options)
        options = options or {}
        options.key_events = options.key_events or {}
        setmetatable(options, self)
        if options.init then
            options:init()
        end
        return options
    end
    function widget_class:getSize()
        return { w = 600, h = 50 }
    end
    return widget_class
end
package.loaded["ui/widget/widget"] = stubWidgetClass()
local warning_count = 0
package.loaded["fleuron/core/plugin_logger"] = { warn = function() warning_count = warning_count + 1 end }
local PageDrawings = dofile("fleuron/widgets/page_drawings.lua")

local passed_count, failed_count = 0, 0
local function runTest(test_name, test_body)
    local succeeded, error_message = pcall(test_body)
    if succeeded then
        passed_count = passed_count + 1
    else
        failed_count = failed_count + 1
        io.stderr:write("FAIL  " .. test_name .. "\n  " .. tostring(error_message) .. "\n")
    end
end
local function assertEqual(actual_value, expected_value, context)
    if actual_value ~= expected_value then
        error((context or "")
            .. " expected=" .. string.format("%q", tostring(expected_value))
            .. " got=" .. string.format("%q", tostring(actual_value)), 2)
    end
end

local function buildBuffer()
    local buffer = { free_count = 0 }
    function buffer:free() self.free_count = self.free_count + 1 end
    return buffer
end

runTest("the images are painted at their place on the page and freed once", function()
    local buffer = buildBuffer()
    local TestDrawings = PageDrawings:extend{ buildDrawings = function(self) self:addDrawing(buffer, 10, 20) end }
    local drawings = TestDrawings:new{}
    local painted = {}
    local page = { pmulalphablitFrom = function(_page, source, left, top)
        table.insert(painted, source == buffer and left .. "," .. top)
    end }
    drawings:paintTo(page, 100, 200)
    assertEqual(table.concat(painted, " "), "110,220")
    drawings:free()
    drawings:free()
    drawings:paintTo(page, 100, 200)
    assertEqual(#painted, 1, "paints after free:")
    assertEqual(buffer.free_count, 1)
end)

runTest("when building fails, nothing is drawn and the finished images are freed", function()
    local buffer = buildBuffer()
    local TestDrawings = PageDrawings:extend{ buildDrawings = function(self)
        self:addDrawing(buffer, 0, 0)
        error("broken image")
    end }
    local drawings = TestDrawings:new{}
    assertEqual(#drawings.drawings, 0)
    assertEqual(buffer.free_count, 1)
    assertEqual(warning_count, 1)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
