-- The categories of the Frame window's Gallery and the frames in them; FrameCatalog says which category a frame is in.
local FrameCatalog = require("fleuron/core/frame_catalog")
local GalleryCategory = require("fleuron/core/gallery_category")

local FrameCategories = {}

local CATEGORIES = {
    GalleryCategory.ALL,
    GalleryCategory.FLORAL,
    GalleryCategory.SCROLLS,
    GalleryCategory.GEOMETRIC,
    GalleryCategory.PATTERNS,
    GalleryCategory.RUSTIC,
}

function FrameCategories.listCategories()
    return CATEGORIES
end

function FrameCategories.listFrameIds(category_id)
    local all_frame_ids = FrameCatalog.listFrameIds()
    if category_id == GalleryCategory.ALL.id then
        return all_frame_ids
    end
    local frame_ids = {}
    for _index, frame_id in ipairs(all_frame_ids) do
        if FrameCatalog.findFrame(frame_id).category_id == category_id then
            table.insert(frame_ids, frame_id)
        end
    end
    return frame_ids
end

return FrameCategories
