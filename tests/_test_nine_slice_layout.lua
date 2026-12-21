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
    return table.concat({ piece.image_x, piece.image_y, piece.image_width, piece.image_height,
        piece.page_x, piece.page_y, piece.page_width, piece.page_height }, " ")
end

local EVEN_INSETS = { left = 100, top = 100, right = 100, bottom = 100 }

runTest("a tall image on a portrait page: short sides match, side edges shrink", function()
    local scaled_width, scaled_height, pieces = NineSliceLayout.listPieces(1000, 2000, EVEN_INSETS, EVEN_INSETS, 500, 800)
    assertEqual(scaled_width, 500)
    assertEqual(scaled_height, 1000)
    assertEqual(#pieces, 8)
    local expected_pieces = {
        "0 0 50 50 0 0 50 50",
        "50 0 400 50 50 0 400 50",
        "450 0 50 50 450 0 50 50",
        "0 50 50 900 0 50 50 700",
        "450 50 50 900 450 50 50 700",
        "0 950 50 50 0 750 50 50",
        "50 950 400 50 50 750 400 50",
        "450 950 50 50 450 750 50 50",
    }
    for index, expected_piece in ipairs(expected_pieces) do
        assertEqual(describePiece(pieces[index]), expected_piece, "piece " .. index)
    end
end)

runTest("a tall image on a landscape page: top and bottom edges stretch", function()
    local _scaled_width, _scaled_height, pieces = NineSliceLayout.listPieces(1000, 2000, EVEN_INSETS, EVEN_INSETS, 800, 500)
    assertEqual(describePiece(pieces[2]), "50 0 400 50 50 0 700 50")
    assertEqual(describePiece(pieces[4]), "0 50 50 900 0 50 50 400")
    assertEqual(describePiece(pieces[8]), "450 950 50 50 750 450 50 50")
end)

runTest("uneven insets keep each corner's own size", function()
    local insets = { left = 100, top = 200, right = 300, bottom = 400 }
    local _scaled_width, _scaled_height, pieces = NineSliceLayout.listPieces(1000, 2000, insets, insets, 500, 800)
    assertEqual(describePiece(pieces[1]), "0 0 50 100 0 0 50 100")
    assertEqual(describePiece(pieces[3]), "350 0 150 100 350 0 150 100")
    assertEqual(describePiece(pieces[6]), "0 800 50 200 0 600 50 200")
    assertEqual(describePiece(pieces[8]), "350 800 150 200 350 600 150 200")
end)

runTest("odd sizes are rounded to whole pixels and the pieces still meet", function()
    local _scaled_width, _scaled_height, pieces = NineSliceLayout.listPieces(1100, 2174, EVEN_INSETS, EVEN_INSETS, 1072, 1448)
    for _index, piece in ipairs(pieces) do
        assertEqual(piece.page_x + piece.page_width <= 1072, true, describePiece(piece))
        assertEqual(piece.page_y + piece.page_height <= 1448, true, describePiece(piece))
    end
    assertEqual(pieces[2].page_x, pieces[1].page_width)
    assertEqual(pieces[3].page_x, pieces[2].page_x + pieces[2].page_width)
    assertEqual(pieces[3].page_x + pieces[3].page_width, 1072)
end)

runTest("a page smaller than the corners leaves out the edges that would have no size", function()
    local insets = { left = 500, top = 100, right = 500, bottom = 100 }
    local _scaled_width, _scaled_height, pieces = NineSliceLayout.listPieces(1000, 2000, insets, insets, 100, 300)
    assertEqual(#pieces, 6)
end)

runTest("edges keep only their inked band next to the outer edge; corners stay whole", function()
    local edge_depths = { left = 20, top = 30, right = 40, bottom = 60 }
    local _scaled_width, _scaled_height, pieces = NineSliceLayout.listPieces(1000, 2000, EVEN_INSETS, edge_depths, 500, 800)
    assertEqual(#pieces, 8)
    assertEqual(describePiece(pieces[1]), "0 0 50 50 0 0 50 50", "top left corner")
    assertEqual(describePiece(pieces[2]), "50 0 400 15 50 0 400 15", "top edge")
    assertEqual(describePiece(pieces[4]), "0 50 10 900 0 50 10 700", "left edge")
    assertEqual(describePiece(pieces[5]), "480 50 20 900 480 50 20 700", "right edge")
    assertEqual(describePiece(pieces[7]), "50 970 400 30 50 770 400 30", "bottom edge")
end)

print(passed_count .. " passed, " .. failed_count .. " failed")
os.exit(failed_count == 0 and 0 or 1)
