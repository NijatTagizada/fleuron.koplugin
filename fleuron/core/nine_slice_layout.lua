-- Cuts a frame image into four corners and four edges and places them on the page; the middle is not drawn.
-- An edge with a motif count repeats its motifs, resized a little so that a whole number of them fills the edge;
-- with a count of 0 it is stretched instead.
-- frame, in pixels of its image: image_width, image_height; corners.<corner>: { width, height }; edge_depths.<side>:
-- how far from the outer edge an edge holds ink, the only part of it that is drawn; motif_counts.<side>;
-- scale: the frame's size at 100% on a page whose short side is REFERENCE_SHORT_SIDE.
-- frame_settings: size_percent, and margin_percents.<side>, the space between the page's edge and the frame in
-- percent of the page's short side, so that equal margins look equal on every side.
local NineSliceLayout = {}

local REFERENCE_SHORT_SIDE = 1072

local function roundLength(length)
    return math.floor(length + 0.5)
end

-- At least one pixel, so a thin part does not disappear on a small page.
local function scaleLength(length, scale)
    return math.max(1, roundLength(length * scale))
end

-- The spans below are lists of segments along one axis: where each lies in the image and on the page.

-- A span of one segment, at the start or the end of the image and the page.
local function buildOuterSpan(image_size, page_size, slice_size, scale, is_at_end)
    local scaled_size = scaleLength(slice_size, scale)
    return { {
        image_start = is_at_end and image_size - slice_size or 0,
        image_size = slice_size,
        page_start = is_at_end and page_size - scaled_size or 0,
        page_size = scaled_size,
    } }
end

-- The span between two corners. A segment holds as many neighbouring motifs as the image has, for fewer joints.
local function buildMiddleSpan(image_size, page_size, first_size, last_size, motif_count, scale)
    local image_length = image_size - first_size - last_size
    local page_start = scaleLength(first_size, scale)
    local page_length = page_size - page_start - scaleLength(last_size, scale)
    if motif_count == 0 then
        return { { image_start = first_size, image_size = image_length, page_start = page_start,
            page_size = page_length } }
    end
    local motif_length = image_length / motif_count
    local page_motif_count = math.max(1, roundLength(page_length / (motif_length * scale)))
    local span = {}
    for motifs_before = 0, page_motif_count - 1, motif_count do
        local segment_motif_count = math.min(motif_count, page_motif_count - motifs_before)
        local segment_start = roundLength(page_length * motifs_before / page_motif_count)
        local segment_end = roundLength(page_length * (motifs_before + segment_motif_count) / page_motif_count)
        table.insert(span, {
            image_start = first_size,
            image_size = roundLength(segment_motif_count * motif_length),
            page_start = page_start + segment_start,
            page_size = segment_end - segment_start,
        })
    end
    return span
end

local function buildPiece(column_span, row_span)
    local first_column, last_column = column_span[1], column_span[#column_span]
    local first_row, last_row = row_span[1], row_span[#row_span]
    local piece = {
        page_x = first_column.page_start,
        page_y = first_row.page_start,
        width = last_column.page_start + last_column.page_size - first_column.page_start,
        height = last_row.page_start + last_row.page_size - first_row.page_start,
        tiles = {},
    }
    for _column_index, column in ipairs(column_span) do
        for _row_index, row in ipairs(row_span) do
            table.insert(piece.tiles, {
                image_x = column.image_start,
                image_y = row.image_start,
                image_width = column.image_size,
                image_height = row.image_size,
                x = column.page_start - piece.page_x,
                y = row.page_start - piece.page_y,
                width = column.page_size,
                height = row.page_size,
            })
        end
    end
    return piece
end

local function listPiecesInArea(frame, scale, area_width, area_height)
    local corners, edge_depths, motif_counts = frame.corners, frame.edge_depths, frame.motif_counts

    local function buildOuterColumn(slice_width, is_right)
        return buildOuterSpan(frame.image_width, area_width, slice_width, scale, is_right)
    end
    local function buildOuterRow(slice_height, is_bottom)
        return buildOuterSpan(frame.image_height, area_height, slice_height, scale, is_bottom)
    end
    local function buildCorner(corner, is_right, is_bottom)
        return buildPiece(buildOuterColumn(corner.width, is_right), buildOuterRow(corner.height, is_bottom))
    end
    local function buildMiddleColumns(left_corner, right_corner, motif_count)
        return buildMiddleSpan(frame.image_width, area_width, left_corner.width, right_corner.width, motif_count, scale)
    end
    local function buildMiddleRows(top_corner, bottom_corner, motif_count)
        return buildMiddleSpan(frame.image_height, area_height, top_corner.height, bottom_corner.height, motif_count,
            scale)
    end

    return {
        buildCorner(corners.top_left, false, false),
        buildCorner(corners.top_right, true, false),
        buildCorner(corners.bottom_left, false, true),
        buildCorner(corners.bottom_right, true, true),
        buildPiece(buildMiddleColumns(corners.top_left, corners.top_right, motif_counts.top),
            buildOuterRow(edge_depths.top, false)),
        buildPiece(buildMiddleColumns(corners.bottom_left, corners.bottom_right, motif_counts.bottom),
            buildOuterRow(edge_depths.bottom, true)),
        buildPiece(buildOuterColumn(edge_depths.left, false),
            buildMiddleRows(corners.top_left, corners.bottom_left, motif_counts.left)),
        buildPiece(buildOuterColumn(edge_depths.right, true),
            buildMiddleRows(corners.top_right, corners.bottom_right, motif_counts.right)),
    }
end

-- The size in percent at which the frame's corners fill corner_part (0 to 1) of the page's short side.
function NineSliceLayout.findSizeForCorners(frame, corner_part)
    local corners = frame.corners
    local longest_pair = math.max(
        corners.top_left.width + corners.top_right.width,
        corners.bottom_left.width + corners.bottom_right.width,
        corners.top_left.height + corners.bottom_left.height,
        corners.top_right.height + corners.bottom_right.height)
    return corner_part * REFERENCE_SHORT_SIDE / (longest_pair * frame.scale) * 100
end

-- Returns the four corners, then the top, bottom, left and right edges: each a rectangle on the page and the tiles
-- that fill it, a tile being a part of the image and the place in the piece it is scaled to.
function NineSliceLayout.listPieces(frame, frame_settings, page_width, page_height)
    local page_short_side = math.min(page_width, page_height)
    local function measureMargin(side)
        return roundLength(frame_settings.margin_percents[side] * page_short_side / 100)
    end
    local scale = frame.scale * frame_settings.size_percent / 100 * page_short_side / REFERENCE_SHORT_SIDE
    local left, top = measureMargin("left"), measureMargin("top")
    local pieces = listPiecesInArea(frame, scale, page_width - left - measureMargin("right"),
        page_height - top - measureMargin("bottom"))
    for _index, piece in ipairs(pieces) do
        piece.page_x = piece.page_x + left
        piece.page_y = piece.page_y + top
    end
    return pieces
end

return NineSliceLayout
