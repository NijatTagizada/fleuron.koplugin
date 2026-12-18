-- The Gallery's ornament categories, by motif. Every built-in ornament is in exactly one built-in category. ALL lists
-- every ornament and MINE the user's own, which are in no other category; MINE is offered only when there are any.
local CustomOrnamentFolder = require("fleuron/core/custom_ornament_folder")
local OrnamentCatalog = require("fleuron/core/ornament_catalog")
local _ = require("fleuron_i18n").gettext

local OrnamentCategories = {}

OrnamentCategories.ALL = "all"
OrnamentCategories.MINE = "mine"

local ALL_CATEGORY = { id = OrnamentCategories.ALL, text = _("All") }
local MINE_CATEGORY = { id = OrnamentCategories.MINE, text = _("Mine") }

local BUILTIN_CATEGORIES = {
    {
        id = "floral",
        text = _("Floral"),
        ornament_ids = {
            "fs_01", "fs_05", "fs_09", "fs_11", "fs_12", "fs_13", "fs_14", "fs_15", "fs_16", "fs_17", "fs_18", "fs_19",
            "fs_20", "fs_21", "pd_15", "pd_18", "vd_02", "vd_04", "vd_06", "vd_08", "vd_12", "vd_13", "vd_14", "vd_15",
            "vd_16", "vd_17", "vd_18", "vd_19", "vd_20", "vd_21", "vd_36", "vd_45", "vd_47", "vd_48", "vd_52", "vd_53",
            "vd_55", "vd_56", "vo_09", "vo_10", "vo_11", "vo_14", "vo_26", "vo_32", "vo_47", "vo_48", "vo_51", "vo_56",
            "vo_64", "vo_65", "vo_66", "vo_67", "vo_69", "vo_71", "vo_73", "vo_80", "vo_82", "vv_02", "vv_03", "vv_04",
            "vv_05", "vv_06", "vv_07", "vv_08", "vv_17", "wc_01", "wc_02", "wc_03", "wc_04", "wc_05", "wc_06"
        },
    },
    {
        id = "scrolls",
        text = _("Scrolls"),
        ornament_ids = {
            "pd_03", "pd_04", "pd_10", "pd_11", "pd_12", "pd_14", "pd_16", "pd_17", "vd_03", "vd_22", "vd_23", "vd_26",
            "vd_28"
        },
    },
    {
        id = "geometric",
        text = _("Geometric"),
        ornament_ids = {
            "vd_24", "vd_27", "vd_29", "vd_30", "vo_04", "vo_19", "vo_20", "vo_21", "vo_22", "vo_23", "vo_24", "vo_38",
            "vv_19"
        },
    },
    {
        id = "emblems",
        text = _("Emblems"),
        ornament_ids = {
            "fs_02", "fs_03", "fs_04", "fs_07", "fs_08", "fs_10", "oc_01", "oc_06", "oc_07", "pd_01", "pd_02", "pd_06",
            "pd_07", "pd_08", "pd_09", "vd_10", "vd_11", "vd_34", "vd_37", "vd_40", "vd_57", "vo_01", "vo_02", "vo_03",
            "vo_05", "vo_06", "vo_07", "vo_15", "vo_16", "vo_17", "vo_29", "vo_31", "vo_34", "vo_35", "vo_36", "vo_37",
            "vo_42", "vo_43", "vo_46", "vo_57", "vo_58", "vo_84", "vv_10", "vv_11", "vv_12", "vv_13", "vv_14", "vv_15",
            "vv_16", "vv_18", "vv_20", "vv_21", "vv_22", "vv_23"
        },
    },
    {
        id = "figures",
        text = _("Figures"),
        ornament_ids = {
            "oc_02", "oc_03", "oc_04", "oc_05", "pd_05", "pd_13", "vd_35", "vd_39", "vo_12", "vo_25", "vo_28", "vo_30",
            "vo_33", "vo_53", "vo_54", "vo_59", "vv_01"
        },
    },
    {
        id = "scenes",
        text = _("Scenes"),
        ornament_ids = {
            "vd_01", "vd_05", "vd_07", "vd_41", "vd_42", "vd_43", "vd_44", "vd_46", "vd_49", "vd_50", "vd_51", "vd_54",
            "vo_08", "vo_13", "vo_18", "vo_40", "vo_41", "vo_45", "vo_49", "vo_50", "vo_52", "vo_55", "vo_61", "vo_70",
            "vo_74", "vo_83"
        },
    },
    {
        id = "objects",
        text = _("Objects"),
        ornament_ids = {
            "fs_06", "vo_44", "vo_60", "vo_62", "vo_68", "vo_72", "vo_75", "vo_76", "vo_77", "vo_78", "vo_79", "vo_81",
            "vo_85"
        },
    },
    {
        id = "sci_fi",
        text = _("Sci-fi"),
        ornament_ids = {
            "fl_01", "fl_02", "fl_03", "fl_04"
        },
    },
}

local CATEGORIES_BY_ID = {}
for _index, category in ipairs({ ALL_CATEGORY, MINE_CATEGORY, unpack(BUILTIN_CATEGORIES) }) do
    CATEGORIES_BY_ID[category.id] = category
end

-- Categories to offer, in order: ALL, MINE when the user has ornaments, then the built-in ones. Each is { id, text }.
function OrnamentCategories.listCategories()
    local categories = { ALL_CATEGORY }
    if #CustomOrnamentFolder.listOrnamentIds() > 0 then
        table.insert(categories, MINE_CATEGORY)
    end
    for _index, category in ipairs(BUILTIN_CATEGORIES) do
        table.insert(categories, category)
    end
    return categories
end

function OrnamentCategories.findText(category_id)
    return CATEGORIES_BY_ID[category_id].text
end

function OrnamentCategories.listOrnamentIds(category_id)
    if category_id == OrnamentCategories.ALL then
        return OrnamentCatalog.listOrnamentIds()
    end
    if category_id == OrnamentCategories.MINE then
        return CustomOrnamentFolder.listOrnamentIds()
    end
    return CATEGORIES_BY_ID[category_id].ornament_ids
end

return OrnamentCategories
