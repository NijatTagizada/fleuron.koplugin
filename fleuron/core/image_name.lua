-- The name shown for a built-in ornament, frame or corner image: its id, written like "VO-06".
local ImageName = {}

function ImageName.format(image_id)
    return (image_id:upper():gsub("_", "-"))
end

return ImageName
