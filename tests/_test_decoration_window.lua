-- Usage: cd into the plugin dir, then `lua tests/_test_decoration_window.lua`.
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
local ProfileWindow = stubWidgetClass()
local applied_profile_ids = {}
function ProfileWindow:applyDraft()
    table.insert(applied_profile_ids, self.draft.is_modified and "saved" or self.draft.profile_id)
end
package.loaded["fleuron/widgets/profile_window"] = ProfileWindow
function ProfileWindow:init() self.built_title = self.title end
package.loaded["fleuron/screens/ui_texts"] = { GALLERY = "Gallery", LAYOUT = "Layout", NAME_WITH_DETAIL = "%1: %2" }
package.loaded["ffi/util"] = {
    template = function(template_text, ...)
        local values = { ... }
        return (template_text:gsub("%%(%d)", function(position) return values[tonumber(position)] end))
    end,
}
local active_profile
package.loaded["fleuron/core/active_choice"] = { resolve = function() return active_profile, true end }
package.loaded["fleuron/core/profile_catalog"] = {
    findDisplayName = function(profile) return profile and profile.name or "Off" end,
}
local DecorationWindow = dofile("fleuron/widgets/decoration_window.lua")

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

local function buildDraft(has_ornament)
    local draft = { profile_id = "custom_1", is_modified = true }
    function draft:hasOrnament() return has_ornament end
    function draft:chooseProfile(profile)
        self.profile_id = profile and profile.id or "off"
        self.is_modified = false
    end
    return draft
end

runTest("applying with an ornament left saves the draft", function()
    DecorationWindow:new{ draft = buildDraft(true) }:applyDraft()
    assertEqual(applied_profile_ids[1], "saved")
end)

runTest("applying with nothing left turns the profile off instead of changing it", function()
    DecorationWindow:new{ draft = buildDraft(false) }:applyDraft()
    assertEqual(applied_profile_ids[2], "off")
end)

runTest("the title names the profile the window changes, or Off", function()
    active_profile = { name = "Mine" }
    assertEqual(DecorationWindow:new{ title = "Frame" }.built_title, "Frame: Mine")
    active_profile = nil
    assertEqual(DecorationWindow:new{ title = "Frame" }.built_title, "Frame: Off")
end)

runTest("the first tab is the gallery, the second the layout", function()
    local TestWindow = DecorationWindow:extend{
        gallery_tab_class = { new = function() return "gallery" end },
        layout_tab_class = { new = function() return "layout" end },
        buildTabOptions = function(_window, tab_options) return tab_options end,
        buildGalleryOptions = function() return {} end,
    }
    assertEqual(TestWindow:new{ selected_tab_index = 1 }:buildTabContent(), "gallery")
    assertEqual(TestWindow:new{ selected_tab_index = 2 }:buildTabContent(), "layout")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
