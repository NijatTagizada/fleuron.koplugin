-- The categories of all galleries, by motif: what each is called on the screen and its id in the code.
-- OrnamentCategories, FrameCategories and CornerCategories say which of them a gallery offers and what is in them.
local _ = require("fleuron_i18n").gettext

local GalleryCategory = {
    ALL = { id = "all", text = _("All") },
    MINE = { id = "mine", text = _("Mine") },
    FLORAL = { id = "floral", text = _("Floral") },
    SCROLLS = { id = "scrolls", text = _("Scrolls") },
    GEOMETRIC = { id = "geometric", text = _("Geometric") },
    PATTERNS = { id = "patterns", text = _("Patterns") },
    RUSTIC = { id = "rustic", text = _("Rustic") },
    WOODCUT = { id = "woodcut", text = _("Woodcut") },
    ANIMALS = { id = "animals", text = _("Animals") },
    EMBLEMS = { id = "emblems", text = _("Emblems") },
    FIGURES = { id = "figures", text = _("Figures") },
    SCENES = { id = "scenes", text = _("Scenes") },
    OBJECTS = { id = "objects", text = _("Objects") },
    SCI_FI = { id = "sci_fi", text = _("Sci-fi") },
}

local TEXTS_BY_ID = {}
for _name, category in pairs(GalleryCategory) do
    TEXTS_BY_ID[category.id] = category.text
end

function GalleryCategory.findText(category_id)
    return TEXTS_BY_ID[category_id]
end

-- What a gallery with the user's own images offers, in order; MINE only when there are any.
function GalleryCategory.listWithMine(custom_folder, builtin_categories)
    local categories = { GalleryCategory.ALL }
    if #custom_folder:listOrnamentIds() > 0 then
        table.insert(categories, GalleryCategory.MINE)
    end
    for _index, category in ipairs(builtin_categories) do
        table.insert(categories, category)
    end
    return categories
end

return GalleryCategory
