-- The corner images, looked up by id. Every built-in corner is in exactly one category; the user's own come from
-- CustomOrnamentFolder, which is read on every listing, so new files show up without a restart.
local GalleryCategory = require("fleuron/core/gallery_category")
local ImageName = require("fleuron/core/image_name")
local PluginPaths = require("fleuron/core/plugin_paths")
local custom_corners = require("fleuron/core/custom_ornament_folder").CORNERS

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

local builtin_corner_ids = {}
local is_builtin_corner_id = {}
for _category_id, category_corner_ids in pairs(CORNER_IDS_BY_CATEGORY_ID) do
    for _index, corner_id in ipairs(category_corner_ids) do
        table.insert(builtin_corner_ids, corner_id)
        is_builtin_corner_id[corner_id] = true
    end
end
table.sort(builtin_corner_ids)

-- All corner ids: the user's own first, then the built-in ones, each part sorted.
function CornerCatalog.listCornerIds()
    return custom_corners:listWithBuiltinIds(builtin_corner_ids)
end

function CornerCatalog.listCategoryCornerIds(category_id)
    return CORNER_IDS_BY_CATEGORY_ID[category_id]
end

-- nil for an unknown id.
function CornerCatalog.findImagePath(corner_id)
    if is_builtin_corner_id[corner_id] then
        return PluginPaths.CORNER_FOLDER .. corner_id .. PluginPaths.PNG_EXTENSION
    end
    return custom_corners:findImagePath(corner_id)
end

-- The user's own corner by its file name, a built-in one like "RC-01".
function CornerCatalog.findDisplayName(corner_id)
    return custom_corners:findDisplayName(corner_id) or ImageName.format(corner_id)
end

return CornerCatalog
