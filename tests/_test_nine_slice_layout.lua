-- Usage: cd into the plugin dir, then `lua tests/_test_nine_slice_layout.lua`.
local NineSliceLayout = dofile("fleuron/core/nine_slice_layout.lua")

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


local function describePiece(piece)
    return table.concat({ piece.page_x, piece.page_y, piece.width, piece.height }, " ")
end

local function describeTile(tile)
    return table.concat({ tile.image_x, tile.image_y, tile.image_width, tile.image_height,
        tile.x, tile.y, tile.width, tile.height }, " ")
end

local function assertPieces(pieces, expected_pieces)
    assertEqual(#pieces, #expected_pieces, "piece count")
    for index, expected_piece in ipairs(expected_pieces) do
        assertEqual(describePiece(pieces[index]), expected_piece, "piece " .. index)
    end
end

local function assertTiles(piece, expected_tiles)
    assertEqual(#piece.tiles, #expected_tiles, "tile count")
    for index, expected_tile in ipairs(expected_tiles) do
        assertEqual(describeTile(piece.tiles[index]), expected_tile, "tile " .. index)
    end
end

-- Half size at 100% on a 1072 pixel wide page.
local function buildFrame(motif_count)
    return {
        image_width = 1000,
        image_height = 2000,
        scale = 0.5,
        corners = {
            top_left = { width = 100, height = 100 },
            top_right = { width = 100, height = 100 },
            bottom_left = { width = 100, height = 100 },
            bottom_right = { width = 100, height = 100 },
        },
        edge_depths = { left = 20, top = 40, right = 60, bottom = 80 },
        motif_counts = { left = motif_count, top = motif_count, right = motif_count, bottom = motif_count },
    }
end

local function buildSettings(size_percent, margin_percents)
    return {
        size_percent = size_percent,
        margin_percents = margin_percents or { left = 0, top = 0, right = 0, bottom = 0 },
    }
end

runTest("without motifs the edges are one stretched tile, cut to their inked depth", function()
    local pieces = NineSliceLayout.listPieces(buildFrame(0), buildSettings(100), 1072, 1448)
    assertPieces(pieces, {
        "0 0 50 50",
        "1022 0 50 50",
        "0 1398 50 50",
        "1022 1398 50 50",
        "50 0 972 20",
        "50 1408 972 40",
        "0 50 10 1348",
        "1042 50 30 1348",
    })
    assertTiles(pieces[1], { "0 0 100 100 0 0 50 50" })
    assertTiles(pieces[4], { "900 1900 100 100 0 0 50 50" })
    assertTiles(pieces[5], { "100 0 800 40 0 0 972 20" })
    assertTiles(pieces[6], { "100 1920 800 80 0 0 972 40" })
    assertTiles(pieces[7], { "0 100 20 1800 0 0 10 1348" })
    assertTiles(pieces[8], { "940 100 60 1800 0 0 30 1348" })
end)

runTest("motifs repeat as often as they fit; the last tile holds the motifs left over", function()
    local pieces = NineSliceLayout.listPieces(buildFrame(4), buildSettings(100), 1072, 1448)
    -- A motif is 200 x 0.5 = 100 pixels wide: 972 / 100 rounds to 10 motifs, in tiles of 4, 4 and 2.
    assertTiles(pieces[5], {
        "100 0 800 40 0 0 389 20",
        "100 0 800 40 389 0 389 20",
        "100 0 400 40 778 0 194 20",
    })
    -- A motif is 450 x 0.5 = 225 pixels high: 1348 / 225 rounds to 6 motifs, in tiles of 4 and 2.
    assertTiles(pieces[7], {
        "0 100 20 1800 0 0 10 899",
        "0 100 20 900 0 899 10 449",
    })
end)

runTest("an edge shorter than one motif still holds one", function()
    local pieces = NineSliceLayout.listPieces(buildFrame(1), buildSettings(100), 1072, 300)
    assertEqual(#pieces[7].tiles, 1)
    assertEqual(pieces[7].tiles[1].image_height, 1800)
end)

runTest("each corner keeps its own size and the edges start and end at it", function()
    local frame = buildFrame(0)
    frame.corners.top_right = { width = 300, height = 200 }
    frame.corners.bottom_right = { width = 160, height = 400 }
    local pieces = NineSliceLayout.listPieces(frame, buildSettings(100), 1072, 1448)
    assertPieces(pieces, {
        "0 0 50 50",
        "922 0 150 100",
        "0 1398 50 50",
        "992 1248 80 200",
        "50 0 872 20",
        "50 1408 942 40",
        "0 50 10 1348",
        "1042 100 30 1148",
    })
    assertTiles(pieces[2], { "700 0 300 200 0 0 150 100" })
    assertTiles(pieces[8], { "940 200 60 1400 0 0 30 1148" })
end)

runTest("the size percent changes corners and depths, and how many motifs fit", function()
    local small_pieces = NineSliceLayout.listPieces(buildFrame(4), buildSettings(60), 1072, 1448)
    assertEqual(describePiece(small_pieces[1]), "0 0 30 30")
    assertEqual(describePiece(small_pieces[5]), "30 0 1012 12")
    assertEqual(#small_pieces[5].tiles, 5)
    local large_pieces = NineSliceLayout.listPieces(buildFrame(4), buildSettings(150), 1072, 1448)
    assertEqual(describePiece(large_pieces[1]), "0 0 75 75")
    assertEqual(describePiece(large_pieces[5]), "75 0 922 30")
    assertEqual(#large_pieces[5].tiles, 2)
end)

runTest("the frame follows the short side of the page in both orientations", function()
    assertEqual(describePiece(NineSliceLayout.listPieces(buildFrame(0), buildSettings(100), 536, 800)[1]), "0 0 25 25")
    assertEqual(describePiece(NineSliceLayout.listPieces(buildFrame(0), buildSettings(100), 800, 536)[1]), "0 0 25 25")
end)

runTest("tiles cover an edge without gaps or overlaps at odd sizes", function()
    for _index, size_percent in ipairs({ 60, 100, 150 }) do
        local pieces = NineSliceLayout.listPieces(buildFrame(3), buildSettings(size_percent), 601, 803)
        local covered_width, covered_height = 0, 0
        for _tile_index, tile in ipairs(pieces[5].tiles) do
            assertEqual(tile.x, covered_width, "top edge at " .. size_percent)
            covered_width = covered_width + tile.width
        end
        for _tile_index, tile in ipairs(pieces[7].tiles) do
            assertEqual(tile.y, covered_height, "left edge at " .. size_percent)
            covered_height = covered_height + tile.height
        end
        assertEqual(covered_width, pieces[5].width)
        assertEqual(covered_height, pieces[7].height)
        assertEqual(pieces[1].width + pieces[5].width + pieces[2].width, 601)
        assertEqual(pieces[1].height + pieces[7].height + pieces[3].height, 803)
    end
end)

runTest("each margin moves its own side inwards, in percent of the page's short side", function()
    local settings = buildSettings(100, { left = 1, top = 2, right = 3, bottom = 4 })
    -- 1% is 10.72 pixels: margins of 11, 21, 32 and 43 pixels.
    local pieces = NineSliceLayout.listPieces(buildFrame(0), settings, 1072, 1448)
    assertEqual(describePiece(pieces[1]), "11 21 50 50")
    assertEqual(describePiece(pieces[4]), "990 1355 50 50")
    assertEqual(describePiece(pieces[5]), "61 21 929 20")
    assertEqual(describePiece(pieces[7]), "11 71 10 1284")
end)

runTest("equal margins are equally wide on every side in landscape too", function()
    local settings = buildSettings(100, { left = 5, top = 5, right = 5, bottom = 5 })
    local pieces = NineSliceLayout.listPieces(buildFrame(0), settings, 800, 600)
    assertEqual(pieces[1].page_x, 30)
    assertEqual(pieces[1].page_y, 30)
    assertEqual(pieces[4].page_x + pieces[4].width, 770)
    assertEqual(pieces[4].page_y + pieces[4].height, 570)
end)

runTest("margins do not change how thick the frame is", function()
    local settings = buildSettings(100, { left = 8, top = 8, right = 8, bottom = 8 })
    for _index, page in ipairs({ { width = 1072, height = 1448 }, { width = 1448, height = 1072 } }) do
        local pieces = NineSliceLayout.listPieces(buildFrame(0), settings, page.width, page.height)
        assertEqual(pieces[1].width, 50)
        assertEqual(pieces[5].height, 20)
        assertEqual(pieces[7].width, 10)
    end
end)

runTest("the size for the corners fills the given part of the short side", function()
    -- Two corners of 100 pixels at half size are 100 of 1072 pixels.
    assertEqual(math.floor(NineSliceLayout.findSizeForCorners(buildFrame(0), 0.5) + 0.5), 536)
    local pieces = NineSliceLayout.listPieces(buildFrame(0), buildSettings(536), 1072, 1448)
    assertEqual(pieces[1].width + pieces[2].width, 536)
end)

runTest("on a very small page every part is still at least one pixel", function()
    for _index, piece in ipairs(NineSliceLayout.listPieces(buildFrame(0), buildSettings(50), 30, 40)) do
        assertEqual(piece.width >= 1 and piece.height >= 1, true, describePiece(piece))
    end
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
