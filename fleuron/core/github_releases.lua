-- Talks to GitHub Releases over HTTP: the release list and the download of a release file.
-- Blocks until the answer arrives or times out, so the caller runs it outside the UI (e.g. in a subprocess).
-- Never raises: failures come back as nil and a short error text.
local http = require("socket/http")
local json = require("json")
local ltn12 = require("ltn12")
local socket = require("socket")
local socketutil = require("socketutil")
local ProjectLinks = require("fleuron/core/project_links")
local ValueTypes = require("fleuron/core/value_types")

local GithubReleases = {}

local SUCCESS_STATUS = 200

-- Returns true, or nil and an error text.
local function request(url, headers, sink, block_timeout, total_timeout)
    socketutil:set_timeout(block_timeout, total_timeout)
    local is_sent, status_or_error = pcall(function()
        return socket.skip(1, http.request{ url = url, method = "GET", headers = headers, sink = sink, redirect = true })
    end)
    socketutil:reset_timeout()
    if not is_sent then
        return nil, tostring(status_or_error)
    end
    if status_or_error ~= SUCCESS_STATUS then
        return nil, "HTTP " .. tostring(status_or_error)
    end
    return true
end

-- The decoded release list, or nil and an error text.
function GithubReleases.fetchReleaseList()
    local chunks = {}
    local is_received, error_text = request(ProjectLinks.RELEASES_API_URL,
        { ["Accept"] = "application/vnd.github+json" }, ltn12.sink.table(chunks),
        socketutil.LARGE_BLOCK_TIMEOUT, socketutil.LARGE_TOTAL_TIMEOUT)
    if not is_received then
        return nil, error_text
    end
    local is_decoded, release_list = pcall(json.decode, table.concat(chunks))
    if not is_decoded or not ValueTypes.isTable(release_list) then
        return nil, "unreadable answer"
    end
    return release_list
end

-- Saves the file at url to file_path. Returns true, or nil and an error text; a failed download leaves no file.
function GithubReleases.downloadFile(url, file_path)
    local file, open_error = io.open(file_path, "wb")
    if not file then
        return nil, tostring(open_error)
    end
    local is_received, error_text = request(url, {}, ltn12.sink.file(file),
        socketutil.FILE_BLOCK_TIMEOUT, socketutil.FILE_TOTAL_TIMEOUT)
    if not is_received then
        os.remove(file_path)
        return nil, error_text
    end
    return true
end

return GithubReleases
