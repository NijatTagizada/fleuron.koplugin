-- Reads a whole file from disk.
local FileReader = {}

-- The file's bytes, or nil when it cannot be opened.
function FileReader.readFile(file_path)
    local file = io.open(file_path, "rb")
    if not file then
        return nil
    end
    local file_content = file:read("*a")
    file:close()
    return file_content
end

return FileReader
