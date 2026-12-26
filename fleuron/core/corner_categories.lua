-- The categories of the Corners window's Gallery; CornerCatalog says which corners are in them.
local CornerCatalog = require("fleuron/core/corner_catalog")
local GalleryCategory = require("fleuron/core/gallery_category")

local CornerCategories = {}

local CATEGORIES = {
    GalleryCategory.ALL,
    GalleryCategory.FLORAL,
    GalleryCategory.SCROLLS,
    GalleryCategory.GEOMETRIC,
    GalleryCategory.WOODCUT,
    GalleryCategory.ANIMALS,
}

function CornerCategories.listCategories()
    return CATEGORIES
end

function CornerCategories.listCornerIds(category_id)
    if category_id == GalleryCategory.ALL.id then
        return CornerCatalog.listCornerIds()
    end
    return CornerCatalog.listCategoryCornerIds(category_id)
end

return CornerCategories
