-- Usage: cd into the plugin dir, then `lua tests/_test_update_flow.lua`.
-- KOReader's network, Trapper and widgets are fakes; release reading and version numbers are the real modules.
local events, shown_widgets = {}, {}
local fake_github = {}
local fake_installer = {}
local is_task_stopped = false

package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["ffi/util"] = {
    template = function(template_text, ...)
        local values = { ... }
        return (template_text:gsub("%%(%d)", function(position) return tostring(values[tonumber(position)]) end))
    end,
}
package.loaded["ui/network/manager"] = { runWhenOnline = function(_manager, callback) callback() end }
-- Like KOReader's serializer: functions cannot be sent back from the subprocess.
local function holdsFunction(value)
    if type(value) == "function" then
        return true
    end
    if type(value) == "table" then
        for key, field in pairs(value) do
            if holdsFunction(key) or holdsFunction(field) then
                return true
            end
        end
    end
    return false
end
-- Like KOReader's Trapper: when the results cannot be sent back, only "completed" comes back.
package.loaded["ui/trapper"] = {
    wrap = function(_trapper, wrapped_function) wrapped_function() end,
    dismissableRunInSubprocess = function(_trapper, task, message)
        table.insert(events, "subprocess: " .. message)
        if is_task_stopped then
            return false
        end
        local results = { n = 0 }
        local function pack(...)
            results = { n = select("#", ...), ... }
        end
        pack(task())
        if holdsFunction(results) then
            return true
        end
        return true, unpack(results, 1, results.n)
    end,
}
package.loaded["ui/uimanager"] = {
    show = function(_uimanager, widget) table.insert(shown_widgets, widget) end,
    close = function(_uimanager, widget) table.insert(events, { "close", widget }) end,
    restartKOReader = function() table.insert(events, "restart") end,
}
package.loaded["ui/widget/textviewer"] = { new = function(_viewer_class, options) options.kind = "viewer" return options end }
package.loaded["fleuron/widgets/popup_dialog"] = { new = function(_dialog_class, options) options.kind = "dialog" return options end }
package.loaded["fleuron/core/github_releases"] = {
    fetchReleaseList = function() return fake_github.release_list, fake_github.error_text end,
    downloadFile = function(url, file_path)
        table.insert(events, "download " .. url .. " -> " .. file_path)
        return fake_github.is_downloaded, fake_github.download_error
    end,
}
package.loaded["fleuron/core/plugin_installer"] = {
    findZipPath = function(plugin_folder) return plugin_folder .. ".zip" end,
    prepareUpdate = function() table.insert(events, "prepare") return fake_installer.is_prepared, fake_installer.error_text end,
    installPreparedUpdate = function() table.insert(events, "install") return fake_installer.is_installed, fake_installer.error_text end,
    removeWorkFiles = function() table.insert(events, "remove work files") end,
}
local UpdateFlow = dofile("fleuron/screens/update_flow.lua")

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
local function assertContains(text, part)
    if not tostring(text):find(part, 1, true) then
        error(string.format("%q does not contain %q", tostring(text), part), 2)
    end
end

local PLUGIN = { fullname = "Fleuron", version = "1.0.0", path = "/plugins/fleuron.koplugin" }
local ZIP_URL = "https://github.com/NijatTagizada/fleuron.koplugin/releases/download/v1.1.0/fleuron.koplugin.zip"
local NEWER_RELEASE_LIST = {
    { tag_name = "v1.1.0", body = "New ornaments", assets = { { name = "fleuron.koplugin.zip", browser_download_url = ZIP_URL } } },
    { tag_name = "v1.0.0", body = "First release" },
}

-- Fresh fakes: GitHub answers with release_list, downloads and installs succeed.
local function startCheck(release_list, error_text)
    events, shown_widgets, is_task_stopped = {}, {}, false
    fake_github = { release_list = release_list, error_text = error_text, is_downloaded = true }
    fake_installer = { is_prepared = true, is_installed = true }
end

local function findButton(button_rows, button_text)
    for _row_index, buttons in ipairs(button_rows) do
        for _button_index, button in ipairs(buttons) do
            if button.text == button_text then
                return button
            end
        end
    end
    error("no button " .. button_text)
end

-- Checks, then taps Download and install in the notes viewer.
local function downloadAndInstall()
    UpdateFlow.checkForUpdates(PLUGIN)
    findButton(shown_widgets[1].buttons_table, "Download and install").callback()
end

runTest("without a newer release the installed version is shown as up to date", function()
    startCheck({ { tag_name = "v1.0.0" } })
    UpdateFlow.checkForUpdates(PLUGIN)
    assertEqual(events[1], "subprocess: Checking for updates…")
    assertEqual(#shown_widgets, 1)
    assertEqual(shown_widgets[1].title, "Fleuron is up to date.")
    assertEqual(shown_widgets[1].message, "v1.0.0")
end)

runTest("a failed check shows the reason and the releases page", function()
    startCheck(nil, "HTTP 503")
    UpdateFlow.checkForUpdates(PLUGIN)
    assertEqual(shown_widgets[1].title, "Could not check for updates.")
    assertContains(shown_widgets[1].message, "HTTP 503")
    assertContains(shown_widgets[1].message, "https://github.com/NijatTagizada/fleuron.koplugin/releases")
end)

runTest("JSON nulls in GitHub's answer do not stop the check", function()
    local json_null = function() end
    startCheck({
        { tag_name = "v1.1.0", body = json_null, assets = { { name = "fleuron.koplugin.zip", label = json_null,
            browser_download_url = ZIP_URL } } },
    })
    UpdateFlow.checkForUpdates(PLUGIN)
    assertEqual(shown_widgets[1].title, "Fleuron v1.1.0 is available")
    assertEqual(shown_widgets[1].text, "v1.1.0\n")
end)

runTest("a check whose subprocess sends nothing back shows only the releases page", function()
    startCheck(nil, nil)
    UpdateFlow.checkForUpdates(PLUGIN)
    assertEqual(shown_widgets[1].title, "Could not check for updates.")
    assertEqual(shown_widgets[1].message:find("nil", 1, true), nil, shown_widgets[1].message)
end)

runTest("a stopped check shows nothing", function()
    startCheck(NEWER_RELEASE_LIST)
    is_task_stopped = true
    UpdateFlow.checkForUpdates(PLUGIN)
    assertEqual(#shown_widgets, 0)
end)

runTest("a newer release shows its notes before anything is downloaded", function()
    startCheck(NEWER_RELEASE_LIST)
    UpdateFlow.checkForUpdates(PLUGIN)
    local notes_viewer = shown_widgets[1]
    assertEqual(notes_viewer.kind, "viewer")
    assertEqual(notes_viewer.title, "Fleuron v1.1.0 is available")
    assertEqual(notes_viewer.text, "v1.1.0\nNew ornaments")
    assertEqual(#events, 1, "only the check ran")
    findButton(notes_viewer.buttons_table, "Cancel").callback()
    assertEqual(events[2][2], notes_viewer)
end)

runTest("Download and install downloads next to the plugin, installs and offers a restart", function()
    startCheck(NEWER_RELEASE_LIST)
    downloadAndInstall()
    assertEqual(events[2][1], "close")
    assertEqual(events[3], "subprocess: Downloading the update…")
    assertEqual(events[4], "download " .. ZIP_URL .. " -> /plugins/fleuron.koplugin.zip")
    assertEqual(events[5], "prepare")
    assertEqual(events[6], "install")
    local restart_dialog = shown_widgets[2]
    assertEqual(restart_dialog.title, "Fleuron v1.1.0 is installed.")
    findButton(restart_dialog.button_rows, "Restart").callback()
    assertEqual(events[#events], "restart")
end)

runTest("a failed download shows the reason and installs nothing", function()
    startCheck(NEWER_RELEASE_LIST)
    fake_github.is_downloaded, fake_github.download_error = nil, "HTTP 404"
    downloadAndInstall()
    assertEqual(events[#events], "download " .. ZIP_URL .. " -> /plugins/fleuron.koplugin.zip")
    assertEqual(shown_widgets[2].title, "Could not install the update.")
    assertContains(shown_widgets[2].message, "HTTP 404")
end)

runTest("a failed install shows the reason", function()
    startCheck(NEWER_RELEASE_LIST)
    fake_installer.is_installed, fake_installer.error_text = nil, "permission denied"
    downloadAndInstall()
    assertEqual(events[#events], "install")
    assertEqual(shown_widgets[2].title, "Could not install the update.")
    assertContains(shown_widgets[2].message, "permission denied")
end)

runTest("a stopped download removes its work files and shows nothing", function()
    startCheck(NEWER_RELEASE_LIST)
    UpdateFlow.checkForUpdates(PLUGIN)
    is_task_stopped = true
    findButton(shown_widgets[1].buttons_table, "Download and install").callback()
    assertEqual(events[#events], "remove work files")
    assertEqual(#shown_widgets, 1)
end)

runTest("a release without the plugin ZIP downloads nothing", function()
    startCheck({ { tag_name = "v1.1.0", body = "Notes" } })
    downloadAndInstall()
    assertEqual(events[#events][1], "close")
    assertEqual(shown_widgets[2].title, "Could not install the update.")
    assertContains(shown_widgets[2].message, "This release has no download file.")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
