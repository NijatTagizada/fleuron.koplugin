-- Usage: cd into the plugin dir, then `lua tests/_test_corner_images.lua`.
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
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["fleuron/core/custom_ornament_folder"] = {
    CORNERS = { findImagePath = function() return nil end },
}
local warning_count = 0
package.loaded["fleuron/core/plugin_logger"] = { warn = function() warning_count = warning_count + 1 end }

-- An image is its rows of letters; a copy moves a rectangle of them, as Blitbuffer does.
local function buildImage(rows)
    local image = { rows = rows }
    function image:getWidth() return #self.rows[1] end
    function image:getHeight() return #self.rows end
    function image:getType() return "type" end
    function image:free() self.is_freed = true end
    function image:blitFrom(source, target_x, target_y, source_x, source_y, width, height)
        for row = 1, height do
            local target_row = self.rows[target_y + row]
            self.rows[target_y + row] = target_row:sub(1, target_x)
                .. source.rows[source_y + row]:sub(source_x + 1, source_x + width)
                .. target_row:sub(target_x + width + 1)
        end
    end
    return image
end
package.loaded["ffi/blitbuffer"] = {
    new = function(width, height)
        local rows = {}
        for row = 1, height do
            rows[row] = string.rep(".", width)
        end
        return buildImage(rows)
    end,
}
package.loaded["ui/renderimage"] = {
    renderImageFile = function(_render_image, image_path)
        if image_path:find("rc_01", 1, true) then
            return buildImage({ "ab", "cd" })
        end
    end,
    scaleBlitBuffer = function(_render_image, image) return image end,
}
local CornerImages = dofile("fleuron/widgets/corner_images.lua")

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

local function describeDrawings(corners_settings)
    local corner_images = CornerImages:new{ width = 10, height = 20, corners_settings = corners_settings }
    local descriptions = {}
    for _index, drawing in ipairs(corner_images.drawings) do
        table.insert(descriptions,
            drawing.page_x .. "," .. drawing.page_y .. " " .. table.concat(drawing.buffer.rows, "/"))
    end
    return table.concat(descriptions, "; ")
end

runTest("each corner is flipped by its own settings", function()
    assertEqual(describeDrawings({
        top_left = { corner_id = "rc_01", size_percent = 20, horizontal_margin_percent = 0,
            vertical_margin_percent = 0 },
        top_right = { corner_id = "rc_01", size_percent = 20, horizontal_margin_percent = 0,
            vertical_margin_percent = 0, is_flipped_horizontally = true },
        bottom_left = { corner_id = "rc_01", size_percent = 20, horizontal_margin_percent = 0,
            vertical_margin_percent = 0, is_flipped_vertically = true },
        bottom_right = { corner_id = "rc_01", size_percent = 20, horizontal_margin_percent = 0,
            vertical_margin_percent = 0, is_flipped_horizontally = true,
            is_flipped_vertically = true },
    }), "0,0 ab/cd; 8,0 ba/dc; 0,18 cd/ab; 8,18 dc/ba")
end)

runTest("each corner has its own distance from each of its edges", function()
    assertEqual(describeDrawings({
        top_left = { corner_id = "rc_01", size_percent = 20, horizontal_margin_percent = 10,
            vertical_margin_percent = 20 },
        bottom_right = { corner_id = "rc_01", size_percent = 20, horizontal_margin_percent = 30,
            vertical_margin_percent = 10 },
    }), "1,2 ab/cd; 5,17 ab/cd")
end)

runTest("a corner without settings or without a readable image stays empty", function()
    assertEqual(describeDrawings({
        top_right = { corner_id = "rc_02", size_percent = 20, horizontal_margin_percent = 0,
            vertical_margin_percent = 0 },
        bottom_right = { corner_id = "rc_01", size_percent = 20, horizontal_margin_percent = 0,
            vertical_margin_percent = 0 },
    }), "8,18 ab/cd")
    assertEqual(warning_count, 0)
end)

runTest("a corner whose image file is gone stays empty, the others are drawn", function()
    assertEqual(describeDrawings({
        top_left = { corner_id = "custom_676f6e652e706e67", size_percent = 20, horizontal_margin_percent = 0,
            vertical_margin_percent = 0 },
        bottom_right = { corner_id = "rc_01", size_percent = 20, horizontal_margin_percent = 0,
            vertical_margin_percent = 0 },
    }), "8,18 ab/cd")
    assertEqual(warning_count, 0)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
