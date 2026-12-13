-- Usage: cd into the plugin dir, then `lua tests/_test_release_reader.lua`.
local ReleaseReader = dofile("fleuron/core/release_reader.lua")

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

local ZIP_URL = "https://github.com/NijatTagizada/fleuron.koplugin/releases/download/v1.2.0/fleuron.koplugin.zip"

local function buildRelease(tag_name, body, assets)
    return { tag_name = tag_name, body = body, assets = assets or {} }
end

runTest("no newer release means no update", function()
    assertEqual(ReleaseReader.readUpdate({ buildRelease("v1.0.0", "First") }, "1.0.0"), nil)
    assertEqual(ReleaseReader.readUpdate({}, "1.0.0"), nil)
end)

runTest("the update is the newest release with its plugin ZIP", function()
    local update = ReleaseReader.readUpdate({
        buildRelease("v1.1.0", "Middle"),
        buildRelease("v1.2.0", "Newest", {
            { name = "source.zip", browser_download_url = "https://example.org/source.zip" },
            { name = "fleuron.koplugin.zip", browser_download_url = ZIP_URL },
        }),
        buildRelease("v1.0.0", "Installed"),
    }, "1.0.0")
    assertEqual(update.version, "1.2.0")
    assertEqual(update.download_url, ZIP_URL)
end)

runTest("notes cover every newer release, newest first, as plain text", function()
    local update = ReleaseReader.readUpdate({
        buildRelease("v1.1.0", "## Fixes\r\n**Faster** menu"),
        buildRelease("v1.2.0", "Use `Gallery`"),
        buildRelease("v1.0.0", "Installed"),
    }, "1.0.0")
    assertEqual(update.notes, "v1.2.0\nUse Gallery\n\nv1.1.0\nFixes\nFaster menu")
end)

runTest("drafts and pre-releases are skipped", function()
    local draft = buildRelease("v1.3.0", "Draft")
    draft.draft = true
    local prerelease = buildRelease("v1.2.0", "Beta")
    prerelease.prerelease = true
    assertEqual(ReleaseReader.readUpdate({ draft, prerelease }, "1.0.0"), nil)
end)

runTest("a release without the plugin ZIP has no download link", function()
    local update = ReleaseReader.readUpdate({ buildRelease("v1.1.0", nil) }, "1.0.0")
    assertEqual(update.download_url, nil)
    assertEqual(update.notes, "v1.1.0\n")
end)

runTest("a broken answer does not raise", function()
    assertEqual(ReleaseReader.readUpdate(nil, "1.0.0"), nil)
    assertEqual(ReleaseReader.readUpdate("error", "1.0.0"), nil)
    assertEqual(ReleaseReader.readUpdate({ "text", { tag_name = 5 }, { tag_name = "" } }, "1.0.0"), nil)
    local update = ReleaseReader.readUpdate({ buildRelease("v1.1.0", "Notes", { "text", { name = "fleuron.koplugin.zip" } }) }, "1.0.0")
    assertEqual(update.download_url, nil)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
