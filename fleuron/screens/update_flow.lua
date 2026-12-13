-- The Check for updates flow: asks GitHub in a subprocess, then shows "up to date", or the notes of every
-- newer release with Download and install; installing downloads and unpacks in a subprocess, swaps the
-- plugin folder and offers a restart. The user can stop the check or the download with a tap.
-- plugin: the Fleuron plugin (fullname and version from _meta.lua, path set by KOReader's plugin loader).
local NetworkMgr = require("ui/network/manager")
local TextViewer = require("ui/widget/textviewer")
local Trapper = require("ui/trapper")
local UIManager = require("ui/uimanager")
local GithubReleases = require("fleuron/core/github_releases")
local PluginInstaller = require("fleuron/core/plugin_installer")
local ProjectLinks = require("fleuron/core/project_links")
local ReleaseReader = require("fleuron/core/release_reader")
local VersionNumber = require("fleuron/core/version_number")
local UiTexts = require("fleuron/screens/ui_texts")
local PopupDialog = require("fleuron/widgets/popup_dialog")
local _ = require("fleuron_i18n").gettext
local T = require("ffi/util").template

local UpdateFlow = {}

local function showDialog(title, message, button_rows)
    UIManager:show(PopupDialog:new{
        title = title,
        message = message,
        button_rows = button_rows or { { { text = UiTexts.OK } } },
    })
end

-- reason is nil when the subprocess sent nothing back.
local function showError(title, reason)
    local releases_page_text = T(_("You can also download the update from %1"), ProjectLinks.RELEASES_PAGE_URL)
    showDialog(title, reason and (tostring(reason) .. "\n\n" .. releases_page_text) or releases_page_text)
end

-- Runs in the subprocess. Returns true and the update (nil when there is none), or nil and an error text.
-- Only plain values can go back to the main process, and the decoded GitHub answer holds LuaJSON's
-- null markers, which are functions; so the answer is read here.
local function fetchUpdate(installed_version)
    local release_list, error_text = GithubReleases.fetchReleaseList()
    if not release_list then
        return nil, error_text
    end
    return true, ReleaseReader.readUpdate(release_list, installed_version)
end

-- Runs in the subprocess. Returns true, or nil and an error text.
local function downloadAndPrepare(plugin_folder, download_url)
    local is_downloaded, error_text = GithubReleases.downloadFile(download_url, PluginInstaller.findZipPath(plugin_folder))
    if not is_downloaded then
        return nil, error_text
    end
    return PluginInstaller.prepareUpdate(plugin_folder)
end

local function installUpdate(plugin, update)
    local install_failed_text = _("Could not install the update.")
    if not update.download_url then
        showError(install_failed_text, _("This release has no download file."))
        return
    end
    Trapper:wrap(function()
        local is_completed, is_prepared, error_text = Trapper:dismissableRunInSubprocess(function()
            return downloadAndPrepare(plugin.path, update.download_url)
        end, _("Downloading the update…"))
        if not is_completed then
            PluginInstaller.removeWorkFiles(plugin.path)
            return
        end
        local is_installed = is_prepared
        if is_prepared then
            is_installed, error_text = PluginInstaller.installPreparedUpdate(plugin.path)
        end
        if not is_installed then
            showError(install_failed_text, error_text)
            return
        end
        showDialog(T(_("%1 %2 is installed."), plugin.fullname, VersionNumber.formatLabel(update.version)),
            _("Restart KOReader to use it."), {
                {
                    { text = _("Later") },
                    { text = _("Restart"), callback = function() UIManager:restartKOReader() end },
                },
            })
    end)
end

local function showUpdate(plugin, update)
    local notes_viewer
    notes_viewer = TextViewer:new{
        title = T(_("%1 %2 is available"), plugin.fullname, VersionNumber.formatLabel(update.version)),
        text = update.notes,
        add_default_buttons = false,
        buttons_table = {
            {
                { text = UiTexts.CANCEL, callback = function() UIManager:close(notes_viewer) end },
                {
                    text = _("Download and install"),
                    callback = function()
                        UIManager:close(notes_viewer)
                        installUpdate(plugin, update)
                    end,
                },
            },
        },
    }
    UIManager:show(notes_viewer)
end

function UpdateFlow.checkForUpdates(plugin)
    NetworkMgr:runWhenOnline(function()
        Trapper:wrap(function()
            local is_completed, is_fetched, update_or_error = Trapper:dismissableRunInSubprocess(function()
                return fetchUpdate(plugin.version)
            end, _("Checking for updates…"))
            if not is_completed then
                return
            end
            if not is_fetched then
                showError(_("Could not check for updates."), update_or_error)
                return
            end
            local update = update_or_error
            if update then
                showUpdate(plugin, update)
            else
                showDialog(T(_("%1 is up to date."), plugin.fullname), VersionNumber.formatLabel(plugin.version))
            end
        end)
    end)
end

return UpdateFlow
