-- Usage: cd into the plugin dir, then `lua tests/_test_github_releases.lua`.
local fake_answer = { status = 200, body = "" }
local sent_requests = {}
local timeout_events = {}

package.loaded["socket/http"] = {
    request = function(request)
        table.insert(sent_requests, request)
        if fake_answer.error_text then
            error(fake_answer.error_text)
        end
        request.sink(fake_answer.body)
        request.sink(nil)
        return 1, fake_answer.status, {}, "status line"
    end,
}
package.loaded["socket"] = { skip = function(count, ...) return select(count + 1, ...) end }
package.loaded["ltn12"] = {
    sink = {
        table = function(chunks)
            return function(chunk)
                if chunk then
                    table.insert(chunks, chunk)
                end
                return 1
            end
        end,
        file = function(file)
            return function(chunk)
                if chunk then
                    file:write(chunk)
                else
                    file:close()
                end
                return 1
            end
        end,
    },
}
package.loaded["socketutil"] = {
    LARGE_BLOCK_TIMEOUT = 10, LARGE_TOTAL_TIMEOUT = 30, FILE_BLOCK_TIMEOUT = 15, FILE_TOTAL_TIMEOUT = 60,
    set_timeout = function(_socketutil, block_timeout) table.insert(timeout_events, "set " .. block_timeout) end,
    reset_timeout = function() table.insert(timeout_events, "reset") end,
}
package.loaded["json"] = {
    decode = function(text)
        if text == "[]" then
            return {}
        end
        error("bad json")
    end,
}
local GithubReleases = dofile("fleuron/core/github_releases.lua")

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

local RELEASES_API_URL = "https://api.github.com/repos/NijatTagizada/fleuron.koplugin/releases"
local ZIP_URL = "https://github.com/NijatTagizada/fleuron.koplugin/releases/download/v1.1.0/fleuron.koplugin.zip"

local function answerWith(status, body, error_text)
    fake_answer = { status = status, body = body or "", error_text = error_text }
    sent_requests, timeout_events = {}, {}
end

local function readFile(file_path)
    local file = io.open(file_path, "rb")
    if not file then
        return nil
    end
    local content = file:read("*a")
    file:close()
    return content
end

runTest("the release list is asked from the project's releases API and decoded", function()
    answerWith(200, "[]")
    local release_list = GithubReleases.fetchReleaseList()
    assertEqual(type(release_list), "table")
    assertEqual(sent_requests[1].url, RELEASES_API_URL)
    assertEqual(sent_requests[1].redirect, true)
    assertEqual(timeout_events[1], "set 10")
    assertEqual(timeout_events[2], "reset")
end)

runTest("an HTTP error or an unreadable answer gives nil and a reason", function()
    answerWith(404, "Not Found")
    local release_list, error_text = GithubReleases.fetchReleaseList()
    assertEqual(release_list, nil)
    assertEqual(error_text, "HTTP 404")
    answerWith(200, "<html>")
    release_list, error_text = GithubReleases.fetchReleaseList()
    assertEqual(release_list, nil)
    assertEqual(error_text, "unreadable answer")
end)

runTest("a failing connection does not raise and still resets the timeouts", function()
    answerWith(nil, nil, "connection refused")
    local release_list, error_text = GithubReleases.fetchReleaseList()
    assertEqual(release_list, nil)
    assertEqual(error_text:find("connection refused", 1, true) ~= nil, true, error_text)
    assertEqual(timeout_events[#timeout_events], "reset")
end)

runTest("a download is saved to the given file with the file timeouts", function()
    local file_path = os.tmpname()
    answerWith(200, "zip bytes")
    assertEqual(GithubReleases.downloadFile(ZIP_URL, file_path), true)
    assertEqual(readFile(file_path), "zip bytes")
    assertEqual(sent_requests[1].url, ZIP_URL)
    assertEqual(timeout_events[1], "set 15")
    os.remove(file_path)
end)

runTest("a failed download leaves no file", function()
    local file_path = os.tmpname()
    answerWith(404, "Not Found")
    local is_downloaded, error_text = GithubReleases.downloadFile(ZIP_URL, file_path)
    assertEqual(is_downloaded, nil)
    assertEqual(error_text, "HTTP 404")
    assertEqual(readFile(file_path), nil)
end)

runTest("a file that cannot be created gives nil and a reason", function()
    answerWith(200, "zip bytes")
    local is_downloaded, error_text = GithubReleases.downloadFile(ZIP_URL, "/no/such/folder/update.zip")
    assertEqual(is_downloaded, nil)
    assertEqual(error_text ~= nil, true)
    assertEqual(#sent_requests, 0)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
