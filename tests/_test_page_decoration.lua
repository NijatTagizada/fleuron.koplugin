-- Usage: cd into the plugin dir, then `lua tests/_test_page_decoration.lua`.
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
local built_images, freed_images = {}, {}
package.loaded["ui/widget/widget"] = stubWidgetClass()
local screen_width, screen_height = 600, 800
package.loaded["device"] = {
    screen = {
        getWidth = function() return screen_width end,
        getHeight = function() return screen_height end,
    },
}
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["fleuron/core/custom_ornament_folder"] = {
    CORNERS = { findImagePath = function() return nil end },
}
local function stubImageClass()
    return {
        new = function(_image_class, options)
            options.paint_count = 0
            function options:paintTo() self.paint_count = self.paint_count + 1 end
            function options:free() table.insert(freed_images, self) end
            table.insert(built_images, options)
            return options
        end,
    }
end
package.loaded["fleuron/widgets/frame_image"] = stubImageClass()
package.loaded["fleuron/widgets/corner_images"] = stubImageClass()
local PageDecoration = dofile("fleuron/widgets/page_decoration.lua")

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

local function buildDecoration(profile)
    built_images, freed_images = {}, {}
    screen_width, screen_height = 600, 800
    local decoration = PageDecoration:new{}
    decoration:setProfile(profile)
    decoration:paintTo(nil, 0, 0)
    return decoration
end

runTest("without a profile, a frame or corners nothing is built", function()
    buildDecoration(nil)
    assertEqual(#built_images, 0, "no profile:")
    buildDecoration({ headpiece = {}, frame = "broken", corners = { top_left = { corner_id = "rc_99" } } })
    assertEqual(#built_images, 0, "broken settings:")
end)

runTest("the frame is built once for the screen, again for a new size or profile, and the old one is freed", function()
    local decoration = buildDecoration({ frame = { frame_id = "cf_13" } })
    decoration:paintTo(nil, 0, 0)
    assertEqual(#built_images, 1)
    assertEqual(built_images[1].paint_count, 2)
    assertEqual(built_images[1].image_path:match("[^/]+/[^/]+$"), "frames/cf_13.png")
    screen_width, screen_height = 800, 600
    decoration:paintTo(nil, 0, 0)
    assertEqual(#built_images, 2, "new size:")
    assertEqual(built_images[2].width, 800)
    decoration:setProfile({ frame = { frame_id = "rf_19" } })
    decoration:paintTo(nil, 0, 0)
    assertEqual(#built_images, 3, "new frame:")
    decoration:setProfile(nil)
    decoration:paintTo(nil, 0, 0)
    assertEqual(#built_images, 3, "no profile:")
    assertEqual(#freed_images, 3)
end)

runTest("corners are built with their values inside the limits", function()
    buildDecoration({ corners = { top_right = { corner_id = "rc_01", size_percent = 1000 } } })
    assertEqual(#built_images, 1)
    assertEqual(built_images[1].corners_settings.top_right.size_percent, 100)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
