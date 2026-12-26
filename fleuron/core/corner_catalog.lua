-- The built-in corner images, looked up by id. Every corner is in exactly one category.
local GalleryCategory = require("fleuron/core/gallery_category")
local ImageName = require("fleuron/core/image_name")
local PluginPaths = require("fleuron/core/plugin_paths")

local CornerCatalog = {}

local ANIMAL_COUNT = 151

local function buildAnimalIds()
    local animal_ids = {}
    for number = 1, ANIMAL_COUNT do
        table.insert(animal_ids, string.format("hm_%03d", number))
    end
    return animal_ids
end

local CORNER_IDS_BY_CATEGORY_ID = {
    [GalleryCategory.FLORAL.id] = {
        "fc_01", "fc_09", "fc_12", "fc_15", "fc_18", "fc_22", "fc_24", "fc_34", "fc_36", "fc_40", "fc_43", "fc_44",
        "fc_47", "fc_51", "rc_01", "rc_13", "rc_14", "rc_20", "rc_35", "rc_37", "rc_38", "rc_39", "rc_65", "rc_66",
        "rc_67", "rc_68", "rc_69", "rc_70", "rc_72", "rc_73",
    },
    [GalleryCategory.SCROLLS.id] = {
        "fc_11", "fc_14", "fc_20", "fc_23", "fc_26", "fc_28", "fc_29", "fc_30", "fc_35", "fc_38", "fc_42", "rc_02",
        "rc_11", "rc_12", "rc_15", "rc_16", "rc_17", "rc_18", "rc_19", "rc_42", "rc_44", "rc_45", "rc_46", "rc_58",
        "rc_63", "rc_64",
    },
    [GalleryCategory.GEOMETRIC.id] = {
        "fc_13", "fc_21", "rc_49", "rc_50", "rc_51", "rc_52", "rc_53", "rc_54", "rc_55", "rc_56", "rc_57",
    },
    [GalleryCategory.WOODCUT.id] = {
        "rc_03", "rc_04", "rc_05", "rc_06", "rc_07", "rc_08", "rc_09", "rc_10", "rc_21", "rc_22", "rc_23", "rc_24",
        "rc_25", "rc_26", "rc_27", "rc_28", "rc_29", "rc_30", "rc_31", "rc_32", "rc_33", "rc_34", "rc_36", "rc_59",
        "rc_60", "rc_61", "rc_62",
    },
    [GalleryCategory.ANIMALS.id] = buildAnimalIds(),
}

local corner_ids = {}
local is_corner_id = {}
for _category_id, category_corner_ids in pairs(CORNER_IDS_BY_CATEGORY_ID) do
    for _index, corner_id in ipairs(category_corner_ids) do
        table.insert(corner_ids, corner_id)
        is_corner_id[corner_id] = true
    end
end
table.sort(corner_ids)

-- All corner ids, sorted; read it, never change it.
function CornerCatalog.listCornerIds()
    return corner_ids
end

function CornerCatalog.listCategoryCornerIds(category_id)
    return CORNER_IDS_BY_CATEGORY_ID[category_id]
end

-- nil for an unknown id.
function CornerCatalog.findImagePath(corner_id)
    if not is_corner_id[corner_id] then
        return nil
    end
    return PluginPaths.CORNER_FOLDER .. corner_id .. PluginPaths.PNG_EXTENSION
end

function CornerCatalog.findDisplayName(corner_id)
    return ImageName.format(corner_id)
end

return CornerCatalog
