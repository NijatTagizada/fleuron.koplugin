-- Usage: cd into the plugin dir, then `lua tests/_test_corner_gallery_tab.lua`.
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
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["fleuron/core/custom_ornament_folder"] = {
    CORNERS = {
        findImagePath = function() return nil end,
        findDisplayName = function() return nil end,
        listWithBuiltinIds = function(_folder, builtin_ids) return builtin_ids end,
    },
}
package.loaded["libs/libkoreader-lfs"] = {}
package.loaded["ffi/sha2"] = {}
package.loaded["fleuron/core/ornament_catalog"] = {}
local CategoryGridTab = stubWidgetClass()
function CategoryGridTab:redraw() self.redraw_count = (self.redraw_count or 0) + 1 end
function CategoryGridTab:chooseRole(role) self.focus_role = role end
package.loaded["fleuron/widgets/category_grid_tab"] = CategoryGridTab
package.loaded["fleuron/screens/ui_metrics"] = {}
local ProfileDraft = require("fleuron/core/profile_draft")
local CornerGalleryTab = dofile("fleuron/screens/corner_gallery_tab.lua")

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

local function buildTab(corners, focus_role)
    return CornerGalleryTab:new{
        draft = ProfileDraft.new({ id = "custom_1", corners = corners }),
        focus_role = focus_role,
        category_id = "geometric",
    }
end

local function listSelectedLabels(cards)
    local labels = {}
    for _index, card in ipairs(cards) do
        if card.is_selected then
            table.insert(labels, card.label)
        end
    end
    return table.concat(labels, " ")
end

runTest("the cards are the category's corners, with the chosen corner's own one selected", function()
    local corners = { top_left = { corner_id = "rc_51" }, top_right = { corner_id = "fc_13" } }
    local cards = buildTab(corners, "top_left"):buildItems()
    assertEqual(#cards, 11)
    assertEqual(listSelectedLabels(cards), "RC-51")
    assertEqual(listSelectedLabels(buildTab(corners, "bottom_left"):buildItems()), "", "empty corner:")
    assertEqual(listSelectedLabels(buildTab(nil, "top_left"):buildItems()), "", "no corners:")
end)

runTest("a tap puts the ornament into the chosen corner, a second one takes it out", function()
    local tab = buildTab({ top_left = { corner_id = "rc_51" } }, "bottom_right")
    tab:buildItems()[1].callback()
    assertEqual(tab.draft:getOrnamentSettings().corners.bottom_right.corner_id, "fc_13")
    assertEqual(tab.draft:getOrnamentSettings().corners.top_left.corner_id, "rc_51")
    tab:buildItems()[1].callback()
    assertEqual(tab.draft:getOrnamentSettings().corners.bottom_right, nil)
    assertEqual(tab.redraw_count, 2)
end)

runTest("the choices are the four corners with their ornaments' names; a tap chooses the corner", function()
    local tab = buildTab({ bottom_left = { corner_id = "rc_51" } }, "top_left")
    local choices = tab:buildChoices()
    local descriptions = {}
    for _index, choice in ipairs(choices) do
        table.insert(descriptions, choice.title .. (choice.detail and " " .. choice.detail or "")
            .. (choice.is_selected and "*" or ""))
    end
    assertEqual(table.concat(descriptions, ", "), "Top left*, Top right, Bottom left RC-51, Bottom right")
    choices[4].callback()
    assertEqual(tab.focus_role, "bottom_right")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
