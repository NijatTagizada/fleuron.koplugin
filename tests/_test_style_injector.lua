-- Usage: cd into the plugin dir, then `lua tests/_test_style_injector.lua`.
local warning_count = 0
package.loaded["logger"] = {
    dbg = function() end, info = function() end, err = function() end,
    warn = function() warning_count = warning_count + 1 end,
}
package.loaded["ui/event"] = {
    new = function(_event_class, handler_name) return { handler = handler_name } end,
}

local StyleInjector = dofile("fleuron/core/style_injector.lua")

local USER_TWEAK_CSS = "p {}"
local FLEURON_CSS = "h1::before {}"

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

local function buildFakeUi(tweak_css_text)
    local style_tweak = {}
    function style_tweak:getCssText()
        return tweak_css_text
    end
    local handled_events = {}
    return {
        styletweak = style_tweak,
        handled_events = handled_events,
        handleEvent = function(_ui, event) table.insert(handled_events, event) end,
    }
end

runTest("our css follows the user's style tweaks", function()
    assertEqual(StyleInjector.appendCss("p { margin: 0 }", FLEURON_CSS), "p { margin: 0 }\nh1::before {}")
end)

runTest("empty sides are left out", function()
    assertEqual(StyleInjector.appendCss("", FLEURON_CSS), FLEURON_CSS)
    assertEqual(StyleInjector.appendCss(nil, FLEURON_CSS), FLEURON_CSS)
    assertEqual(StyleInjector.appendCss(USER_TWEAK_CSS, nil), USER_TWEAK_CSS)
    assertEqual(StyleInjector.appendCss(USER_TWEAK_CSS, ""), USER_TWEAK_CSS)
    assertEqual(StyleInjector.appendCss(nil, nil), nil)
end)

runTest("installed hook reads the current css on every call", function()
    local fake_ui = buildFakeUi(USER_TWEAK_CSS)
    local current_css_text = nil
    assertEqual(StyleInjector.install(fake_ui, function() return current_css_text end), true)
    assertEqual(fake_ui.styletweak:getCssText(), USER_TWEAK_CSS)
    current_css_text = FLEURON_CSS
    assertEqual(fake_ui.styletweak:getCssText(), "p {}\nh1::before {}")
end)

runTest("hook is installed only once per style tweak", function()
    local fake_ui = buildFakeUi(USER_TWEAK_CSS)
    assertEqual(StyleInjector.install(fake_ui, function() return "first {}" end), true)
    assertEqual(StyleInjector.install(fake_ui, function() return "second {}" end), false)
    assertEqual(fake_ui.styletweak:getCssText(), "p {}\nfirst {}")
end)

runTest("failing ornament css keeps the user's tweaks", function()
    local fake_ui = buildFakeUi(USER_TWEAK_CSS)
    StyleInjector.install(fake_ui, function() error("broken profile") end)
    warning_count = 0
    assertEqual(fake_ui.styletweak:getCssText(), USER_TWEAK_CSS)
    assertEqual(warning_count, 1)
end)

runTest("reader without style tweaks is left alone", function()
    assertEqual(StyleInjector.install({}, function() return FLEURON_CSS end), false)
end)

runTest("reapply sends ApplyStyleSheet", function()
    local fake_ui = buildFakeUi("")
    StyleInjector.reapply(fake_ui)
    assertEqual(#fake_ui.handled_events, 1)
    assertEqual(fake_ui.handled_events[1].handler, "ApplyStyleSheet")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
