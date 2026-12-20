-- Usage: cd into the plugin dir, then `lua tests/_test_preview_grid_tab.lua`.
-- Checks the choice cards of the tabs: which ones there are, their places and what a tap changes.
local created_cards = {}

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
    "ui/widget/horizontalspan", "ui/widget/verticalgroup", "ui/widget/verticalspan", "fleuron/widgets/ornament_grid",
    "fleuron/widgets/ornament_preview", "fleuron/widgets/paged_grid",
}) do
    package.loaded[module_name] = stubWidgetClass()
end
package.loaded["fleuron/widgets/ornament_preview"].getSize = function() return { w = 200, h = 300 } end
package.loaded["fleuron/widgets/paged_grid"].getSize = function() return { w = 580, h = 250 } end
package.loaded["fleuron/widgets/choice_card"] = {
    new = function(_card_class, options)
        table.insert(created_cards, options)
        return options
    end,
}
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["ui/geometry"] = { new = function(_geometry_class, rectangle) return rectangle end }
package.loaded["ui/uimanager"] = { setDirty = function() end }
package.loaded["fleuron/core/ornament_catalog"] = {
    findImagePath = function(ornament_id) return ornament_id .. ".png" end,
    findDisplayName = function(ornament_id) return ornament_id:upper() end,
}
package.loaded["fleuron/screens/preset_cards"] = { buildCards = function() return {} end }
package.loaded["fleuron/screens/ui_metrics"] = {
    CONTENT_PADDING = 10, GAP = 10, CHOICE_CARD_HEIGHT = 80, MINIMUM_PREVIEW_HEIGHT = 200,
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

-- A 600 x 580 tab; the stubbed items leave 300 px for the preview and the cards.
local function buildTab(tab_class, options)
    created_cards = {}
    options.width, options.height, options.draft = 600, 580, DRAFT
    options.buildItems = function() return {} end
    return tab_class:new(options)
end

runTest("the cards show each role's ornament and mark the role the tab edits", function()
    buildTab(PreviewGridTab, { focus_role = "tailpiece" })
    assertEqual(#created_cards, 2)
    assertEqual(created_cards[1].title, "Headpiece")
    assertEqual(created_cards[1].detail, "LEAF")
    assertEqual(created_cards[1].image_path, "leaf.png")
    assertEqual(created_cards[1].is_selected, false)
    assertEqual(created_cards[2].title, "Tailpiece")
    assertEqual(created_cards[2].detail, nil)
    assertEqual(created_cards[2].image_path, nil)
    assertEqual(created_cards[2].is_selected, true)
end)

runTest("next to the preview the cards are stacked and together as high as it", function()
    buildTab(PreviewGridTab, { focus_role = "headpiece" })
    assertEqual(created_cards[1].width, 370)
    assertEqual(created_cards[1].height + 10 + created_cards[2].height, 300)
end)

runTest("without the preview the cards stand side by side", function()
    buildTab(PreviewGridTab, { focus_role = "headpiece", is_preview_shown = false })
    assertEqual(created_cards[1].width + 10 + created_cards[2].width, 580)
    assertEqual(created_cards[1].height, 80)
end)

runTest("a tap on a role card edits that role and opens on its own page", function()
    local chosen_roles = {}
    local tab = buildTab(PreviewGridTab, {
        focus_role = "headpiece",
        page_number = 4,
        on_role_change = function(role) table.insert(chosen_roles, role) end,
    })
    created_cards[2].callback()
    assertEqual(tab.focus_role, "tailpiece")
    assertEqual(chosen_roles[1], "tailpiece")
    assertEqual(tab.page_number, nil)
    assertEqual(created_cards[4].is_selected, true)
end)

runTest("the Presets cards choose between all books and this book", function()
    local chosen_scopes = {}
    buildTab(PresetsTab, { on_scope_change = function(is_for_all_books) table.insert(chosen_scopes, is_for_all_books) end })
    assertEqual(created_cards[1].title, "All books")
    assertEqual(created_cards[1].is_selected, true)
    created_cards[2].callback()
    assertEqual(chosen_scopes[1], false)
    assertEqual(created_cards[3].is_selected, false)
    assertEqual(created_cards[4].is_selected, true)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
