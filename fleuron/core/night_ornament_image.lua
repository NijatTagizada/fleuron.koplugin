-- Night versions of ornament images, made from the normal PNG while the reader runs and kept in memory for the
-- session.
-- In night mode with "Invert Images" on, crengine paints transparent pixels white (a white box on the dark page)
-- and shows opaque pixels in their own colors. So the night version is opaque on black: grays are inverted to
-- match the inverted text, other colors stay as they are.
-- Only PNGs get a night version. A JPG has no transparency and its compression leaves near-gray pixels that would
-- stay light around the ornament, so it is shown as it is, with its own background.
local Blitbuffer = require("ffi/blitbuffer")
local OrnamentCatalog = require("fleuron/core/ornament_catalog")
local PluginLogger = require("fleuron/core/plugin_logger")
local RenderImage = require("ui/renderimage")
local ffi = require("ffi")
local sha2 = require("ffi/sha2")
require("ffi/lodepng_h")
require("ffi/posix_h")

local NightOrnamentImage = {}

local FULL_CHANNEL = 255
local CHANNEL_BIT_DEPTH = 8

local night_png_base64_by_ornament_id = {}
local lodepng = nil

local function scaleByAlpha(channel, alpha)
    return math.floor(channel * alpha / FULL_CHANNEL + 0.5)
end

-- Night color of one pixel: red, green, blue as they look on a black background. All values are 0-255.
function NightOrnamentImage.convertPixel(red, green, blue, alpha)
    if red == green and green == blue then
        red = FULL_CHANNEL - red
        green, blue = red, red
    end
    return scaleByAlpha(red, alpha), scaleByAlpha(green, alpha), scaleByAlpha(blue, alpha)
end

local function buildNightImage(source_image)
    local width, height = source_image:getWidth(), source_image:getHeight()
    local night_image = Blitbuffer.new(width, height, Blitbuffer.TYPE_BBRGB32)
    for y_position = 0, height - 1 do
        for x_position = 0, width - 1 do
            local color = source_image:getPixel(x_position, y_position):getColorRGB32()
            local red, green, blue = NightOrnamentImage.convertPixel(color.r, color.g, color.b, color.alpha)
            night_image:setPixel(x_position, y_position, Blitbuffer.ColorRGB32(red, green, blue, FULL_CHANNEL))
        end
    end
    return night_image
end

-- PNG bytes of an RGB32 image, or nil when lodepng fails. KOReader's ffi/png only writes to a file, so lodepng's
-- in-memory encoder is called directly.
local function encodePng(image)
    ---@diagnostic disable-next-line: undefined-field
    lodepng = lodepng or ffi.loadlib("lodepng")
    local state = ffi.new("LodePNGState[1]")
    lodepng.lodepng_state_init(state)
    state[0].info_raw.colortype = lodepng.LCT_RGBA
    state[0].info_raw.bitdepth = CHANNEL_BIT_DEPTH
    local output = ffi.new("unsigned char*[1]")
    local output_size = ffi.new("size_t[1]")
    local error_code = lodepng.lodepng_encode(output, output_size, ffi.cast("unsigned char*", image.data),
        image:getWidth(), image:getHeight(), state)
    lodepng.lodepng_state_cleanup(state)
    local png_bytes = nil
    if error_code == 0 then
        png_bytes = ffi.string(output[0], output_size[0])
    end
    ffi.C.free(output[0])
    return png_bytes
end

local function makeNightPngBase64(png_path)
    local source_image = RenderImage:renderImageFile(png_path, false)
    if not source_image then
        return nil
    end
    local night_image = buildNightImage(source_image)
    source_image:free()
    local png_bytes = encodePng(night_image)
    night_image:free()
    return png_bytes and sha2.bin_to_base64(png_bytes)
end

-- Base64 night PNG of the ornament, or nil when it cannot be made; the caller then uses the normal image.
function NightOrnamentImage.findPngBase64(ornament_id)
    local cached_png_base64 = night_png_base64_by_ornament_id[ornament_id]
    if cached_png_base64 then
        return cached_png_base64
    end
    local png_path = OrnamentCatalog.findPngPath(ornament_id)
    if not png_path then
        return nil
    end
    local has_succeeded, png_base64 = pcall(makeNightPngBase64, png_path)
    if not has_succeeded then
        PluginLogger.warn("cannot make night ornament", ornament_id, png_base64)
        return nil
    end
    night_png_base64_by_ornament_id[ornament_id] = png_base64
    return png_base64
end

return NightOrnamentImage
