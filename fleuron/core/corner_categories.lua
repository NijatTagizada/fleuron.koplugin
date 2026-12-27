-- The categories of the Corners window's Gallery; CornerCatalog says which built-in corners are in them. MINE lists the
-- user's own, which are in no other category but ALL.
local CornerCatalog = require("fleuron/core/corner_catalog")
local GalleryCategory = require("fleuron/core/gallery_category")
local custom_corners = require("fleuron/core/custom_ornament_folder").CORNERS

local CornerCategories = {}

local BUILTIN_CATEGORIES = {
    GalleryCategory.FLORAL,
    GalleryCategory.SCROLLS,
    GalleryCategory.GEOMETRIC,
    GalleryCategory.WOODCUT,
    GalleryCategory.ANIMALS,
}

function CornerCategories.listCategories()
    return GalleryCategory.listWithMine(custom_corners, BUILTIN_CATEGORIES)
end

function CornerCategories.listCornerIds(category_id)
    if category_id == GalleryCategory.ALL.id then
        return CornerCatalog.listCornerIds()
    end
    if category_id == GalleryCategory.MINE.id then
        return custom_corners:listOrnamentIds()
    end
    return CornerCatalog.listCategoryCornerIds(category_id)
end

return CornerCategories
