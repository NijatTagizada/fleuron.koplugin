-- Usage: cd into the plugin dir, then `lua tests/_test_night_ornament_image.lua`.
local KNOWN_ORNAMENT_ID, BROKEN_ORNAMENT_ID = "known", "broken"
local ENCODED_PNG_BYTES = "PNGBYTES"

local logged_warnings = {}
package.loaded["fleuron/core/plugin_logger"] = {
    warn = function(...) table.insert(logged_warnings, { ... }) end,
}
package.loaded["fleuron/core/ornament_catalog"] = {
    findImagePath = function(ornament_id)
        if ornament_id == KNOWN_ORNAMENT_ID or ornament_id == BROKEN_ORNAMENT_ID then
            return ornament_id .. ".png"
        end
        return nil
    end,
}

-- A 2x1 source: an opaque black pixel and a fully transparent one.
local SOURCE_PIXELS = {
    [0] = { r = 0, g = 0, b = 0, alpha = 255 },
    [1] = { r = 0, g = 0, b = 0, alpha = 0 },
}
local render_count = 0
package.loaded["ui/renderimage"] = {
    renderImageFile = function(_render_image, png_path)
        if png_path == BROKEN_ORNAMENT_ID .. ".png" then
            error("cannot decode")
        end
        render_count = render_count + 1
        return {
            getWidth = function() return 2 end,
            getHeight = function() return 1 end,
            getPixel = function(_image, x_position)
                return { getColorRGB32 = function() return SOURCE_PIXELS[x_position] end }
            end,
            free = function() end,
        }
    end,
}

local night_images = {}
package.loaded["ffi/blitbuffer"] = {
    TYPE_BBRGB32 = "rgb32",
    ColorRGB32 = function(red, green, blue, alpha) return { r = red, g = green, b = blue, alpha = alpha } end,
    new = function(width, height)
        local night_image = {
            pixels = {},
            data = "pixel data",
            getWidth = function() return width end,
            getHeight = function() return height end,
            setPixel = function(image, x_position, _y_position, color) image.pixels[x_position] = color end,
            free = function() end,
        }
        table.insert(night_images, night_image)
        return night_image
    end,
}
package.loaded["ffi"] = {
    loadlib = function()
        return {
            LCT_RGBA = 6,
            lodepng_state_init = function() end,
            lodepng_state_cleanup = function() end,
            lodepng_encode = function(output, output_size)
                output[0] = ENCODED_PNG_BYTES
                output_size[0] = #ENCODED_PNG_BYTES
                return 0
            end,
        }
    end,
    new = function() return { [0] = { info_raw = {} } } end,
    cast = function(_type_name, value) return value end,
    string = function(bytes) return bytes end,
    C = { free = function() end },
}
package.loaded["ffi/sha2"] = { bin_to_base64 = function(binary_string) return "base64(" .. binary_string .. ")" end }
package.loaded["ffi/lodepng_h"] = true
package.loaded["ffi/posix_h"] = true

local NightOrnamentImage = dofile("fleuron/core/night_ornament_image.lua")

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
local function assertPixel(source_pixel, expected_red, expected_green, expected_blue)
    local red, green, blue = NightOrnamentImage.convertPixel(unpack(source_pixel))
    assertEqual(red, expected_red, "red")
    assertEqual(green, expected_green, "green")
    assertEqual(blue, expected_blue, "blue")
end

runTest("opaque black becomes white", function()
    assertPixel({ 0, 0, 0, 255 }, 255, 255, 255)
end)

runTest("opaque gray is inverted", function()
    assertPixel({ 64, 64, 64, 255 }, 191, 191, 191)
end)

runTest("transparent pixel becomes black", function()
    assertPixel({ 0, 0, 0, 0 }, 0, 0, 0)
end)

runTest("half transparent black edge becomes a gray on black", function()
    assertPixel({ 0, 0, 0, 128 }, 128, 128, 128)
end)

runTest("opaque color keeps its color", function()
    assertPixel({ 200, 30, 40, 255 }, 200, 30, 40)
end)

runTest("half transparent color is darkened by its alpha, not inverted", function()
    assertPixel({ 200, 30, 40, 51 }, 40, 6, 8)
end)

runTest("night image is built from the ornament's pixels and encoded", function()
    assertEqual(NightOrnamentImage.findPngBase64(KNOWN_ORNAMENT_ID), "base64(" .. ENCODED_PNG_BYTES .. ")")
    local night_pixels = night_images[#night_images].pixels
    assertEqual(night_pixels[0].r, 255, "black ornament pixel")
    assertEqual(night_pixels[1].r, 0, "transparent pixel")
    assertEqual(night_pixels[1].alpha, 255, "night image is opaque")
end)

runTest("night image is made once per ornament", function()
    local render_count_before = render_count
    NightOrnamentImage.findPngBase64(KNOWN_ORNAMENT_ID)
    NightOrnamentImage.findPngBase64(KNOWN_ORNAMENT_ID)
    assertEqual(render_count, render_count_before)
end)

runTest("unknown ornament gives nil", function()
    assertEqual(NightOrnamentImage.findPngBase64("missing"), nil)
end)

runTest("an image that cannot be decoded gives nil and a warning", function()
    local warning_count_before = #logged_warnings
    assertEqual(NightOrnamentImage.findPngBase64(BROKEN_ORNAMENT_ID), nil)
    assertEqual(#logged_warnings, warning_count_before + 1)
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
