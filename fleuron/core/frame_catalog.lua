-- The built-in page frames, looked up by id: the category of each and the sizes NineSliceLayout cuts its image by.
local GalleryCategory = require("fleuron/core/gallery_category")
local PluginPaths = require("fleuron/core/plugin_paths")

local FrameCatalog = {}

local PNG_EXTENSION = PluginPaths.PNG_EXTENSION

local function buildSides(left, top, right, bottom)
    return { left = left, top = top, right = right, bottom = bottom }
end

-- Each corner is { width, height }.
local function buildCorners(top_left, top_right, bottom_left, bottom_right)
    local function buildCorner(size)
        return { width = size[1], height = size[2] }
    end
    return {
        top_left = buildCorner(top_left),
        top_right = buildCorner(top_right),
        bottom_left = buildCorner(bottom_left),
        bottom_right = buildCorner(bottom_right),
    }
end

local function buildEqualCorners(width, height)
    local size = { width, height }
    return buildCorners(size, size, size, size)
end

local NO_MOTIFS = buildSides(0, 0, 0, 0)
-- The whole edge is repeated as one motif.
local ONE_MOTIF = buildSides(1, 1, 1, 1)

local FRAMES = {
    cf_01 = {
        category_id = GalleryCategory.FLORAL.id,
        image_width = 1100,
        image_height = 1450,
        scale = 0.62,
        corners = buildEqualCorners(275, 275),
        edge_depths = buildSides(10, 8, 9, 8),
        motif_counts = NO_MOTIFS,
    },
    cf_02 = {
        category_id = GalleryCategory.SCROLLS.id,
        image_width = 1100,
        image_height = 1100,
        scale = 0.52,
        corners = buildEqualCorners(330, 330),
        edge_depths = buildSides(27, 27, 27, 27),
        motif_counts = NO_MOTIFS,
    },
    cf_03 = {
        category_id = GalleryCategory.SCROLLS.id,
        image_width = 1100,
        image_height = 1100,
        scale = 0.52,
        corners = buildEqualCorners(372, 372),
        edge_depths = buildSides(61, 61, 62, 62),
        motif_counts = NO_MOTIFS,
    },
    cf_04 = {
        category_id = GalleryCategory.FLORAL.id,
        image_width = 1837,
        image_height = 1100,
        scale = 0.43,
        corners = buildCorners({ 396, 396 }, { 396, 435 }, { 396, 396 }, { 396, 396 }),
        edge_depths = buildSides(95, 74, 89, 27),
        motif_counts = NO_MOTIFS,
    },
    cf_05 = {
        category_id = GalleryCategory.SCROLLS.id,
        image_width = 1688,
        image_height = 1100,
        scale = 0.37,
        corners = buildEqualCorners(538, 525),
        edge_depths = buildSides(99, 44, 99, 44),
        motif_counts = NO_MOTIFS,
    },
    cf_06 = {
        category_id = GalleryCategory.SCROLLS.id,
        image_width = 1713,
        image_height = 1100,
        scale = 0.39,
        corners = buildEqualCorners(440, 440),
        edge_depths = buildSides(66, 46, 65, 46),
        motif_counts = NO_MOTIFS,
    },
    cf_07 = {
        category_id = GalleryCategory.SCROLLS.id,
        image_width = 1100,
        image_height = 1584,
        scale = 0.8,
        corners = buildEqualCorners(154, 154),
        edge_depths = buildSides(27, 27, 27, 27),
        motif_counts = NO_MOTIFS,
    },
    cf_08 = {
        category_id = GalleryCategory.RUSTIC.id,
        image_width = 1100,
        image_height = 1508,
        scale = 0.8,
        corners = buildEqualCorners(110, 110),
        edge_depths = buildSides(42, 32, 44, 32),
        motif_counts = NO_MOTIFS,
    },
    cf_09 = {
        category_id = GalleryCategory.GEOMETRIC.id,
        image_width = 1100,
        image_height = 1385,
        scale = 0.53,
        corners = buildEqualCorners(220, 220),
        edge_depths = buildSides(87, 87, 87, 87),
        motif_counts = NO_MOTIFS,
    },
    cf_11 = {
        category_id = GalleryCategory.GEOMETRIC.id,
        image_width = 1100,
        image_height = 1444,
        scale = 0.78,
        corners = buildEqualCorners(176, 176),
        edge_depths = buildSides(59, 58, 59, 58),
        motif_counts = NO_MOTIFS,
    },
    cf_13 = {
        category_id = GalleryCategory.RUSTIC.id,
        image_width = 1100,
        image_height = 1635,
        scale = 0.42,
        corners = buildEqualCorners(132, 132),
        edge_depths = buildSides(83, 88, 85, 110),
        motif_counts = ONE_MOTIF,
    },
    cf_14 = {
        category_id = GalleryCategory.RUSTIC.id,
        image_width = 1100,
        image_height = 1579,
        scale = 0.46,
        corners = buildEqualCorners(165, 165),
        edge_depths = buildSides(101, 95, 91, 97),
        motif_counts = NO_MOTIFS,
    },
    ff_04 = {
        category_id = GalleryCategory.GEOMETRIC.id,
        image_width = 1100,
        image_height = 1444,
        scale = 0.6,
        corners = buildEqualCorners(143, 143),
        edge_depths = buildSides(77, 77, 75, 77),
        motif_counts = NO_MOTIFS,
    },
    ff_05 = {
        category_id = GalleryCategory.SCROLLS.id,
        image_width = 1100,
        image_height = 1444,
        scale = 0.62,
        corners = buildEqualCorners(280, 280),
        edge_depths = buildSides(26, 29, 25, 29),
        motif_counts = NO_MOTIFS,
    },
    ff_07 = {
        category_id = GalleryCategory.GEOMETRIC.id,
        image_width = 1100,
        image_height = 1585,
        scale = 0.8,
        corners = buildEqualCorners(132, 132),
        edge_depths = buildSides(19, 17, 17, 19),
        motif_counts = NO_MOTIFS,
    },
    ff_09 = {
        category_id = GalleryCategory.GEOMETRIC.id,
        image_width = 1100,
        image_height = 1357,
        scale = 0.52,
        corners = buildEqualCorners(268, 268),
        edge_depths = buildSides(85, 88, 89, 88),
        motif_counts = NO_MOTIFS,
    },
    ff_10 = {
        category_id = GalleryCategory.FLORAL.id,
        image_width = 1100,
        image_height = 1415,
        scale = 0.8,
        corners = buildEqualCorners(132, 132),
        edge_depths = buildSides(54, 43, 46, 42),
        motif_counts = NO_MOTIFS,
    },
    ff_12 = {
        category_id = GalleryCategory.GEOMETRIC.id,
        image_width = 1100,
        image_height = 1555,
        scale = 0.54,
        corners = buildEqualCorners(132, 132),
        edge_depths = buildSides(61, 85, 61, 85),
        motif_counts = NO_MOTIFS,
    },
    ff_13 = {
        category_id = GalleryCategory.SCROLLS.id,
        image_width = 1100,
        image_height = 1100,
        scale = 0.52,
        corners = buildEqualCorners(396, 396),
        edge_depths = buildSides(57, 57, 57, 57),
        motif_counts = NO_MOTIFS,
    },
    ff_14 = {
        category_id = GalleryCategory.SCROLLS.id,
        image_width = 1100,
        image_height = 1100,
        scale = 0.62,
        corners = buildEqualCorners(351, 351),
        edge_depths = buildSides(57, 57, 57, 57),
        motif_counts = NO_MOTIFS,
    },
    ff_15 = {
        category_id = GalleryCategory.SCROLLS.id,
        image_width = 1100,
        image_height = 1100,
        scale = 0.52,
        corners = buildEqualCorners(427, 427),
        edge_depths = buildSides(87, 87, 87, 87),
        motif_counts = NO_MOTIFS,
    },
    ff_16 = {
        category_id = GalleryCategory.SCROLLS.id,
        image_width = 1100,
        image_height = 1585,
        scale = 0.47,
        corners = buildEqualCorners(416, 416),
        edge_depths = buildSides(9, 55, 7, 56),
        motif_counts = NO_MOTIFS,
    },
    ff_18 = {
        category_id = GalleryCategory.SCROLLS.id,
        image_width = 1100,
        image_height = 1100,
        scale = 0.29,
        corners = buildEqualCorners(342, 342),
        edge_depths = buildSides(157, 157, 157, 157),
        motif_counts = NO_MOTIFS,
    },
    rf_01 = {
        category_id = GalleryCategory.PATTERNS.id,
        image_width = 1100,
        image_height = 1588,
        scale = 0.36,
        corners = buildCorners({ 146, 146 }, { 288, 146 }, { 146, 271 }, { 278, 273 }),
        edge_depths = buildSides(126, 122, 127, 126),
        motif_counts = buildSides(7, 4, 7, 4),
    },
    rf_02 = {
        category_id = GalleryCategory.PATTERNS.id,
        image_width = 1100,
        image_height = 1580,
        scale = 0.64,
        corners = buildCorners({ 82, 82 }, { 120, 82 }, { 82, 90 }, { 113, 90 }),
        edge_depths = buildSides(72, 65, 66, 49),
        motif_counts = buildSides(22, 14, 22, 14),
    },
    rf_16 = {
        category_id = GalleryCategory.PATTERNS.id,
        image_width = 1113,
        image_height = 1100,
        scale = 0.43,
        corners = buildCorners({ 121, 121 }, { 266, 121 }, { 121, 263 }, { 270, 261 }),
        edge_depths = buildSides(103, 97, 101, 106),
        motif_counts = buildSides(4, 4, 4, 4),
    },
    rf_17 = {
        category_id = GalleryCategory.PATTERNS.id,
        image_width = 1100,
        image_height = 1868,
        scale = 0.48,
        corners = buildCorners({ 110, 110 }, { 201, 110 }, { 110, 185 }, { 194, 190 }),
        edge_depths = buildSides(95, 92, 96, 95),
        motif_counts = buildSides(14, 7, 14, 7),
    },
    rf_18 = {
        category_id = GalleryCategory.PATTERNS.id,
        image_width = 1675,
        image_height = 1100,
        scale = 0.8,
        corners = buildCorners({ 62, 62 }, { 76, 62 }, { 62, 90 }, { 72, 77 }),
        edge_depths = buildSides(44, 49, 44, 54),
        motif_counts = buildSides(21, 34, 21, 34),
    },
    rf_19 = {
        category_id = GalleryCategory.PATTERNS.id,
        image_width = 2540,
        image_height = 1100,
        scale = 0.24,
        corners = buildCorners({ 224, 224 }, { 329, 224 }, { 224, 327 }, { 327, 327 }),
        edge_depths = buildSides(193, 191, 189, 195),
        motif_counts = buildSides(3, 11, 3, 11),
    },
    rf_44 = {
        category_id = GalleryCategory.RUSTIC.id,
        image_width = 1100,
        image_height = 1528,
        scale = 0.25,
        corners = buildEqualCorners(220, 220),
        edge_depths = buildSides(183, 180, 141, 161),
        motif_counts = ONE_MOTIF,
    },
    rf_45 = {
        category_id = GalleryCategory.FLORAL.id,
        image_width = 1448,
        image_height = 1100,
        scale = 0.55,
        corners = buildEqualCorners(330, 330),
        edge_depths = buildSides(84, 62, 74, 83),
        motif_counts = NO_MOTIFS,
    },
    rf_48 = {
        category_id = GalleryCategory.PATTERNS.id,
        image_width = 1100,
        image_height = 1793,
        scale = 0.57,
        corners = buildCorners({ 93, 93 }, { 93, 93 }, { 93, 121 }, { 93, 282 }),
        edge_depths = buildSides(81, 78, 81, 76),
        motif_counts = buildSides(47, 9, 6, 9),
    },
    rf_52 = {
        category_id = GalleryCategory.SCROLLS.id,
        image_width = 1100,
        image_height = 1445,
        scale = 0.8,
        corners = buildEqualCorners(176, 176),
        edge_depths = buildSides(14, 20, 20, 14),
        motif_counts = NO_MOTIFS,
    },
    rf_53 = {
        category_id = GalleryCategory.PATTERNS.id,
        image_width = 1100,
        image_height = 1478,
        scale = 0.47,
        corners = buildEqualCorners(143, 143),
        edge_depths = buildSides(97, 90, 97, 97),
        motif_counts = NO_MOTIFS,
    },
    rf_55 = {
        category_id = GalleryCategory.FLORAL.id,
        image_width = 1100,
        image_height = 1482,
        scale = 0.8,
        corners = buildEqualCorners(187, 187),
        edge_depths = buildSides(31, 31, 35, 31),
        motif_counts = ONE_MOTIF,
    },
    vf_05 = {
        category_id = GalleryCategory.PATTERNS.id,
        image_width = 1537,
        image_height = 1100,
        scale = 0.75,
        corners = buildCorners({ 50, 50 }, { 48, 50 }, { 50, 50 }, { 48, 50 }),
        edge_depths = buildSides(52, 52, 52, 52),
        motif_counts = buildSides(7, 10, 7, 10),
    },
    vf_08 = {
        category_id = GalleryCategory.FLORAL.id,
        image_width = 1100,
        image_height = 1691,
        scale = 0.45,
        corners = buildCorners({ 590, 600 }, { 80, 80 }, { 90, 130 }, { 575, 651 }),
        edge_depths = buildSides(60, 60, 75, 60),
        motif_counts = NO_MOTIFS,
    },
    vf_10 = {
        category_id = GalleryCategory.FLORAL.id,
        image_width = 1100,
        image_height = 2174,
        scale = 0.6,
        corners = buildEqualCorners(200, 270),
        edge_depths = buildSides(55, 50, 55, 50),
        motif_counts = NO_MOTIFS,
    },
    vf_15 = {
        category_id = GalleryCategory.SCROLLS.id,
        image_width = 1722,
        image_height = 1100,
        scale = 0.7,
        corners = buildCorners({ 240, 240 }, { 240, 273 }, { 240, 240 }, { 240, 273 }),
        edge_depths = buildSides(65, 65, 65, 65),
        motif_counts = NO_MOTIFS,
    },
    vf_16 = {
        category_id = GalleryCategory.PATTERNS.id,
        image_width = 1100,
        image_height = 1663,
        scale = 0.6,
        corners = buildEqualCorners(137, 138),
        edge_depths = buildSides(66, 138, 66, 138),
        motif_counts = buildSides(10, 6, 10, 6),
    },
    vf_21 = {
        category_id = GalleryCategory.RUSTIC.id,
        image_width = 1100,
        image_height = 1563,
        scale = 0.65,
        corners = buildCorners({ 90, 100 }, { 230, 500 }, { 110, 100 }, { 110, 110 }),
        edge_depths = buildSides(60, 40, 120, 45),
        motif_counts = NO_MOTIFS,
    },
    vf_23 = {
        category_id = GalleryCategory.SCROLLS.id,
        image_width = 1686,
        image_height = 1100,
        scale = 0.6,
        corners = buildCorners({ 110, 60 }, { 150, 60 }, { 430, 250 }, { 470, 250 }),
        edge_depths = buildSides(110, 45, 150, 150),
        motif_counts = NO_MOTIFS,
    },
    vf_27 = {
        category_id = GalleryCategory.FLORAL.id,
        image_width = 2900,
        image_height = 1100,
        scale = 0.4,
        corners = buildCorners({ 300, 200 }, { 650, 440 }, { 480, 620 }, { 130, 110 }),
        edge_depths = buildSides(90, 115, 150, 110),
        motif_counts = NO_MOTIFS,
    },
    vf_32 = {
        category_id = GalleryCategory.PATTERNS.id,
        image_width = 2990,
        image_height = 1100,
        scale = 0.6,
        corners = buildEqualCorners(80, 85),
        edge_depths = buildSides(85, 85, 85, 90),
        motif_counts = buildSides(4, 12, 4, 12),
    },
}

local frame_ids = {}
for frame_id in pairs(FRAMES) do
    table.insert(frame_ids, frame_id)
end
table.sort(frame_ids)

-- All frame ids, sorted; read it, never change it.
function FrameCatalog.listFrameIds()
    return frame_ids
end

-- nil for an unknown id.
function FrameCatalog.findFrame(frame_id)
    return FRAMES[frame_id]
end

function FrameCatalog.buildImagePath(frame_id)
    return PluginPaths.FRAME_FOLDER .. frame_id .. PNG_EXTENSION
end

-- The same image at a quarter of the size.
function FrameCatalog.buildSmallImagePath(frame_id)
    return PluginPaths.SMALL_FRAME_FOLDER .. frame_id .. PNG_EXTENSION
end

return FrameCatalog
