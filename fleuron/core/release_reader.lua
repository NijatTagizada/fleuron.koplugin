-- Reads GitHub's release list: the releases newer than the installed version, their notes as plain text
-- (Markdown headings, bold and code marks removed) and the plugin ZIP of the newest one.
-- Drafts and pre-releases are skipped.
local ValueTypes = require("fleuron/core/value_types")
local VersionNumber = require("fleuron/core/version_number")

local ReleaseReader = {
    ASSET_NAME = "fleuron.koplugin.zip",
}

local function findDownloadUrl(assets)
    for _index, asset in ipairs(ValueTypes.readTable(assets) or {}) do
        if ValueTypes.isTable(asset) and asset.name == ReleaseReader.ASSET_NAME
                and ValueTypes.isNonEmptyString(asset.browser_download_url) then
            return asset.browser_download_url
        end
    end
    return nil
end

local function readPlainNotes(notes)
    if not ValueTypes.isString(notes) then
        return ""
    end
    return (notes:gsub("\r\n", "\n"):gsub("#+%s*", ""):gsub("%*%*(.-)%*%*", "%1"):gsub("`(.-)`", "%1"))
end

-- Published releases newer than installed_version, newest first, each { version, release }.
local function collectNewerReleases(releases_data, installed_version)
    local newer_releases = {}
    for _index, release in ipairs(ValueTypes.readTable(releases_data) or {}) do
        if ValueTypes.isTable(release) and not release.draft and not release.prerelease
                and ValueTypes.isNonEmptyString(release.tag_name) then
            local version = VersionNumber.readTag(release.tag_name)
            if VersionNumber.isNewer(version, installed_version) then
                table.insert(newer_releases, { version = version, release = release })
            end
        end
    end
    table.sort(newer_releases, function(first, second) return VersionNumber.isNewer(first.version, second.version) end)
    return newer_releases
end

-- Returns { version, download_url, notes } for the newest release, or nil when there is no newer one.
-- download_url is nil when that release has no plugin ZIP; notes cover every newer release, newest first.
function ReleaseReader.readUpdate(releases_data, installed_version)
    local newer_releases = collectNewerReleases(releases_data, installed_version)
    if #newer_releases == 0 then
        return nil
    end
    local notes = {}
    for _index, newer_release in ipairs(newer_releases) do
        table.insert(notes, VersionNumber.formatLabel(newer_release.version) .. "\n" .. readPlainNotes(newer_release.release.body))
    end
    return {
        version = newer_releases[1].version,
        download_url = findDownloadUrl(newer_releases[1].release.assets),
        notes = table.concat(notes, "\n\n"),
    }
end

return ReleaseReader
