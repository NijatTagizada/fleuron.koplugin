-- Usage: cd into the plugin dir, then `lua tests/_test_preview_grid_tab.lua`.
-- Checks the choice beside the preview: what it offers, its place and what a tap changes.
local created_lists = {}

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
        options.ges_events = options.ges_events or {}
        setmetatable(options, self)
        if options.init then
            options:init()
        end
        return options
    end
    return widget_class
end
for _index, module_name in ipairs({
    "ui/widget/container/framecontainer", "ui/widget/container/inputcontainer", "ui/widget/horizontalgroup",
    "ui/widget/horizontalspan", "ui/widget/verticalgroup", "fleuron/widgets/separator_line", "fleuron/widgets/ornament_grid",
    "fleuron/widgets/ornament_preview", "fleuron/widgets/paged_grid",
}) do
    package.loaded[module_name] = stubWidgetClass()
end
package.loaded["fleuron/widgets/ornament_preview"].getSize = function() return { w = 200, h = 300 } end
local created_grids = {}
package.loaded["fleuron/widgets/paged_grid"].getSize = function() return { w = 580, h = 250 } end
package.loaded["fleuron/widgets/paged_grid"].init = function(grid) table.insert(created_grids, grid) end
package.loaded["fleuron/widgets/radio_list"] = {
    new = function(_list_class, options)
        table.insert(created_lists, options)
        options.getSize = function() return { w = options.width, h = 50 } end
        return options
    end,
}
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["ui/geometry"] = { new = function(_geometry_class, rectangle) return rectangle end }
package.loaded["ui/uimanager"] = { setDirty = function() end }
package.loaded["fleuron/core/ornament_catalog"] = {
    findDisplayName = function(ornament_id) return ornament_id:upper() end,
}
package.loaded["fleuron/screens/preset_cards"] = { buildCards = function() return {} end }
package.loaded["fleuron/screens/ui_metrics"] = {
    CONTENT_PADDING = 10, GAP = 10, SEPARATOR_LINE_HEIGHT = 2, MINIMUM_PREVIEW_HEIGHT = 200,
    MINIMUM_PRESET_CARD_WIDTH = 180,
}
local PreviewGridTab = dofile("fleuron/widgets/preview_grid_tab.lua")
package.loaded["fleuron/widgets/preview_grid_tab"] = PreviewGridTab
local PresetsTab = dofile("fleuron/screens/presets_tab.lua")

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

local DRAFT = {
    getOrnamentSettings = function() return { headpiece = { ornament_id = "leaf" } } end,
    getSourceProfileId = function() return "off" end,
}

-- A 600 x 580 tab; the stubbed preview is 200 px wide and a list is 50 px high.
local function buildTab(tab_class, options)
    created_lists, created_grids = {}, {}
    options.width, options.height, options.draft = 600, 580, DRAFT
    options.buildItems = function() return {} end
    return tab_class:new(options)
end

runTest("the choice names each role's ornament and marks the role the tab edits", function()
    buildTab(PreviewGridTab, { focus_role = "tailpiece" })
    local choices = created_lists[1].choices
    assertEqual(#choices, 2)
    assertEqual(choices[1].title, "Headpiece")
    assertEqual(choices[1].detail, "LEAF")
    assertEqual(choices[1].is_selected, false)
    assertEqual(choices[2].title, "Tailpiece")
    assertEqual(choices[2].detail, nil)
    assertEqual(choices[2].is_selected, true)
end)

runTest("the choice is stacked in the width the preview leaves", function()
    buildTab(PreviewGridTab, { focus_role = "headpiece" })
    assertEqual(created_lists[1].is_stacked, true)
    assertEqual(created_lists[1].width, 370)
    assertEqual(created_grids[1].max_height, 338)
end)

runTest("without the preview the choice is one row and the items get all the height it leaves", function()
    buildTab(PreviewGridTab, { focus_role = "headpiece", is_preview_shown = false })
    assertEqual(created_lists[1].is_stacked, false)
    assertEqual(created_lists[1].width, 580)
    assertEqual(created_grids[1].max_height, 488)
end)

runTest("choosing the other role edits it and opens once on its selected item", function()
    local chosen_roles = {}
    local tab = buildTab(PreviewGridTab, {
        focus_role = "headpiece",
        page_number = 4,
        on_role_change = function(role) table.insert(chosen_roles, role) end,
    })
    created_lists[1].choices[2].callback()
    assertEqual(tab.focus_role, "tailpiece")
    assertEqual(chosen_roles[1], "tailpiece")
    assertEqual(created_grids[#created_grids].is_opening_on_selected, true)
    assertEqual(tab.is_opening_on_selected, false, "only once:")
    assertEqual(created_lists[2].choices[2].is_selected, true)
end)

runTest("Presets chooses between all books and this book", function()
    local chosen_scopes = {}
    buildTab(PresetsTab, { on_scope_change = function(is_for_all_books) table.insert(chosen_scopes, is_for_all_books) end })
    assertEqual(created_lists[1].choices[1].title, "All books")
    assertEqual(created_lists[1].choices[1].is_selected, true)
    created_lists[1].choices[2].callback()
    assertEqual(chosen_scopes[1], false)
    assertEqual(created_lists[2].choices[1].is_selected, false)
    assertEqual(created_lists[2].choices[2].is_selected, true)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
