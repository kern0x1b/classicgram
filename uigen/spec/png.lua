local SIGNATURE = "\137PNG\r\n\26\n"

local function be32(data, at)
    local a, b, c, d = data:byte(at, at + 3)
    return ((a * 256 + b) * 256 + c) * 256 + d
end

function png_size(file)
    if not os.isfile(file) then
        return nil
    end
    local data = io.readfile(file, {encoding = "binary"})
    if data:sub(1, 8) ~= SIGNATURE or data:sub(13, 16) ~= "IHDR" then
        return nil, file .. " is not a PNG"
    end
    return {width = be32(data, 17), height = be32(data, 21)}
end

function image_asset(dir, name)
    local size = png_size(path.join(dir, name .. "@2x.png"))
    if size then
        return {width = size.width, height = size.height, scale = 2}
    end
    size = png_size(path.join(dir, name .. ".png"))
    if size then
        return {width = size.width, height = size.height, scale = 1}
    end
    return nil
end
