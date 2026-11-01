local CRC_TABLE = {}
for n = 0, 255 do
    local c = n
    for _ = 1, 8 do
        if (c & 1) == 1 then
            c = 0xEDB88320 ~ (c >> 1)
        else
            c = c >> 1
        end
    end
    CRC_TABLE[n] = c
end

local PALETTE = {
    {0.36, 0.62, 0.95},
    {0.95, 0.52, 0.35},
    {0.42, 0.78, 0.54},
    {0.74, 0.46, 0.92},
    {0.95, 0.78, 0.32},
    {0.38, 0.74, 0.80},
}

local function crc32(text)
    local crc = 0xFFFFFFFF
    for i = 1, #text do
        crc = CRC_TABLE[(crc ~ text:byte(i)) & 0xFF] ~ (crc >> 8)
    end
    return crc ~ 0xFFFFFFFF
end

local function adler32(text)
    local a, b = 1, 0
    for i = 1, #text do
        a = (a + text:byte(i)) % 65521
        b = (b + a) % 65521
    end
    return (b << 16) | a
end

local function be32(n)
    return string.pack(">I4", n)
end

local function le16(n)
    return string.pack("<I2", n)
end

local function le32(n)
    return string.pack("<I4", n)
end

local function stored_blocks(data)
    local blocks = {}
    local position = 1
    repeat
        local chunk = data:sub(position, position + 65534)
        position = position + #chunk
        local final = position > #data and 1 or 0
        blocks[#blocks + 1] = string.char(final) .. le16(#chunk) .. le16((~#chunk) & 0xFFFF) .. chunk
    until final == 1
    return table.concat(blocks)
end

local function zlib_stored(data)
    return "\x78\x01" .. stored_blocks(data) .. be32(adler32(data))
end

local function gzip_stored(data)
    return "\x1f\x8b\x08\x00\x00\x00\x00\x00\x00\xff" .. stored_blocks(data) .. le32(crc32(data)) .. le32(#data)
end

local function png_chunk(kind, data)
    return be32(#data) .. kind .. data .. be32(crc32(kind .. data))
end

local function png(width, height, pixel)
    local rows = {}
    for y = 0, height - 1 do
        local row = {0}
        for x = 0, width - 1 do
            local r, g, b = pixel(x, y)
            row[#row + 1] = r
            row[#row + 1] = g
            row[#row + 1] = b
        end
        rows[#rows + 1] = string.char(table.unpack(row))
    end
    local header = be32(width) .. be32(height) .. string.char(8, 2, 0, 0, 0)
    return "\x89PNG\r\n\x1a\n" .. png_chunk("IHDR", header) .. png_chunk("IDAT", zlib_stored(table.concat(rows))) .. png_chunk("IEND", "")
end

local function channel(value)
    return math.floor(value * 255 + 0.5)
end

local function mix(first, second, t)
    return {
        first[1] + (second[1] - first[1]) * t,
        first[2] + (second[2] - first[2]) * t,
        first[3] + (second[3] - first[3]) * t,
    }
end

local function avatar(seed)
    local size = 160
    local first = PALETTE[seed % #PALETTE + 1]
    local second = PALETTE[(seed + 3) % #PALETTE + 1]
    local lighter = mix(first, {1, 1, 1}, 0.35)
    local radius = size * 0.32
    return png(size, size, function(x, y)
        local color = mix(first, second, (x + y) / (2 * size - 2))
        local dx, dy = x - size / 2, y - size / 2
        if dx * dx + dy * dy < radius * radius then
            color = lighter
        end
        return channel(color[1]), channel(color[2]), channel(color[3])
    end)
end

local function tgs(index)
    local color = PALETTE[index % #PALETTE + 1]
    local json = string.format(
        '{"v":"5.7.4","fr":30,"ip":0,"op":30,"w":512,"h":512,"nm":"demo %d","ddd":0,"assets":[],"layers":[{"ddd":0,"ind":1,"ty":4,"nm":"shape","sr":1,"ks":{"o":{"a":0,"k":100},"r":{"a":0,"k":0},"p":{"a":0,"k":[256,256,0]},"a":{"a":0,"k":[0,0,0]},"s":{"a":0,"k":[100,100,100]}},"ao":0,"shapes":[{"ty":"gr","it":[{"ty":"el","p":{"a":0,"k":[0,0]},"s":{"a":0,"k":[300,300]},"nm":"e"},{"ty":"fl","c":{"a":0,"k":[%.3f,%.3f,%.3f,1]},"o":{"a":0,"k":100},"r":1,"nm":"f"},{"ty":"tr","p":{"a":0,"k":[0,0]},"a":{"a":0,"k":[0,0]},"s":{"a":0,"k":[100,100]},"r":{"a":0,"k":0},"o":{"a":0,"k":100},"sk":{"a":0,"k":0},"sa":{"a":0,"k":0}}],"nm":"g"}],"ip":0,"op":30,"st":0,"bm":0}]}',
        index, color[1], color[2], color[3])
    return gzip_stored(json)
end

local function photo(seed)
    local width, height = 320, 240
    local first = PALETTE[seed % #PALETTE + 1]
    local second = PALETTE[(seed + 2) % #PALETTE + 1]
    local light = mix(first, {1, 1, 1}, 0.4)
    return png(width, height, function(x, y)
        local color = mix(first, second, (x / width + y / height) / 2)
        local dx, dy = x - width * 0.62, y - height * 0.45
        if dx * dx + dy * dy < 40 * 40 then
            color = light
        end
        if x > 30 and x < 130 and y > 150 and y < 200 then
            color = second
        end
        return channel(color[1]), channel(color[2]), channel(color[3])
    end)
end

local function itinerary()
    return table.concat({
        "Coast trip, plan v3",
        "",
        "Friday    Train to the harbour, check in at the guesthouse, dinner at the noodle bar.",
        "Saturday  Bike the river route, lunch at the market, museum in the afternoon.",
        "Sunday    Early ferry, two hours on the cliffs, train home at 18:40.",
        "",
        "Budget: 240 per person, split evenly. Bring a warm layer for the ferry.",
    }, "\n") .. "\n"
end

local function write_if_changed(file, content)
    if not (os.isfile(file) and io.readfile(file) == content) then
        io.writefile(file, content)
    end
end

local GROUP_PHOTOS = {"2000001", "2000002", "2000003", "2000004", "1000001700001", "1000001700002", "1000001700003"}

function generate(outdir)
    for index = 1, 12 do
        write_if_changed(path.join(outdir, string.format("avatar_%d.png", 1000000 + index)), avatar(index))
    end
    for index, group in ipairs(GROUP_PHOTOS) do
        write_if_changed(path.join(outdir, "group_" .. group .. ".png"), avatar(index + 5))
    end
    for index = 1, 8 do
        write_if_changed(path.join(outdir, string.format("photo_%d.png", index)), photo(index))
    end
    for index = 1, 3 do
        write_if_changed(path.join(outdir, string.format("sticker_%d.tgs", index)), tgs(index))
    end
    write_if_changed(path.join(outdir, "itinerary.txt"), itinerary())
end
