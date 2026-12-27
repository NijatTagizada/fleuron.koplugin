-- Reads files from disk.
local FileReader = {}

-- The file's bytes, only the first byte_count of them when it is given; nil when the file cannot be read.
function FileReader.readFile(file_path, byte_count)
    local file = io.open(file_path, "rb")
    if not file then
        return nil
    end
    local file_content = file:read(byte_count or "*a")
    file:close()
    return file_content
end

return FileReader
