-- Usage: cd into the plugin dir, then `lua tests/_test_frame_catalog.lua`.
package.loaded["fleuron_i18n"] = { gettext = function(message) return message end }
package.loaded["fleuron/core/plugin_paths"] = {
    PNG_EXTENSION = ".png",
    FRAME_FOLDER = "fleuron/frames/",
    SMALL_FRAME_FOLDER = "fleuron/small_frames/",
}

local FrameCatalog = dofile("fleuron/core/frame_catalog.lua")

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

local frame_ids = {}
for file_name in io.popen('ls "fleuron/frames"'):lines() do
    table.insert(frame_ids, file_name:match("^(.+)%.png$"))
end

local function readBigEndianNumber(bytes)
    local number = 0
    for index = 1, #bytes do
        number = number * 256 + bytes:byte(index)
    end
    return number
end

-- A PNG holds its width and height in bytes 17-24.
local function readImageSize(image_path)
    local image_file = assert(io.open(image_path, "rb"))
    local header = image_file:read(24)
    image_file:close()
    return readBigEndianNumber(header:sub(17, 20)), readBigEndianNumber(header:sub(21, 24))
end

runTest("every frame image is in the catalog with its own size", function()
    assertEqual(#frame_ids, 44, "image count")
    for _index, frame_id in ipairs(frame_ids) do
        local frame = FrameCatalog.findFrame(frame_id)
        assertEqual(frame ~= nil, true, frame_id .. " in the catalog:")
        local image_width, image_height = readImageSize(FrameCatalog.buildImagePath(frame_id))
        assertEqual(frame.image_width, image_width, frame_id .. " width:")
        assertEqual(frame.image_height, image_height, frame_id .. " height:")
    end
end)

runTest("every frame has a small copy, a quarter of its size", function()
    for _index, frame_id in ipairs(frame_ids) do
        local image_width, image_height = readImageSize(FrameCatalog.buildImagePath(frame_id))
        local small_width, small_height = readImageSize(FrameCatalog.buildSmallImagePath(frame_id))
        assertEqual(math.abs(small_width - image_width / 4) < 1, true, frame_id .. " width:")
        assertEqual(math.abs(small_height - image_height / 4) < 1, true, frame_id .. " height:")
    end
end)

runTest("the list has every image's id, sorted", function()
    assertEqual(table.concat(FrameCatalog.listFrameIds(), " "), table.concat(frame_ids, " "))
end)

runTest("an unknown id has no frame", function()
    assertEqual(FrameCatalog.findFrame("rf_99"), nil)
end)

runTest("the categories hold the expected number of frames", function()
    local frame_count_by_category_id = {}
    for _index, frame_id in ipairs(frame_ids) do
        local category_id = FrameCatalog.findFrame(frame_id).category_id
        frame_count_by_category_id[category_id] = (frame_count_by_category_id[category_id] or 0) + 1
    end
    local expected_counts = { floral = 8, scrolls = 14, geometric = 6, patterns = 11, rustic = 5 }
    for category_id, expected_count in pairs(expected_counts) do
        assertEqual(frame_count_by_category_id[category_id], expected_count, category_id)
    end
end)

runTest("the corners of a frame leave room for its edges", function()
    for _index, frame_id in ipairs(frame_ids) do
        local frame = FrameCatalog.findFrame(frame_id)
        local corners = frame.corners
        local function assertRoom(first_size, last_size, image_size)
            assertEqual(first_size + last_size < image_size, true, frame_id .. " has room:")
        end
        assertRoom(corners.top_left.width, corners.top_right.width, frame.image_width)
        assertRoom(corners.bottom_left.width, corners.bottom_right.width, frame.image_width)
        assertRoom(corners.top_left.height, corners.bottom_left.height, frame.image_height)
        assertRoom(corners.top_right.height, corners.bottom_right.height, frame.image_height)
    end
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
