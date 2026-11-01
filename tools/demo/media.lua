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

local function gzip_stored(data)
    return "\x1f\x8b\x08\x00\x00\x00\x00\x00\x00\xff" .. stored_blocks(data) .. le32(crc32(data)) .. le32(#data)
end

local function tgs(index)
    local color = PALETTE[index % #PALETTE + 1]
    local json = string.format(
        '{"v":"5.7.4","fr":30,"ip":0,"op":30,"w":512,"h":512,"nm":"demo %d","ddd":0,"assets":[],"layers":[{"ddd":0,"ind":1,"ty":4,"nm":"shape","sr":1,"ks":{"o":{"a":0,"k":100},"r":{"a":0,"k":0},"p":{"a":0,"k":[256,256,0]},"a":{"a":0,"k":[0,0,0]},"s":{"a":0,"k":[100,100,100]}},"ao":0,"shapes":[{"ty":"gr","it":[{"ty":"el","p":{"a":0,"k":[0,0]},"s":{"a":0,"k":[300,300]},"nm":"e"},{"ty":"fl","c":{"a":0,"k":[%.3f,%.3f,%.3f,1]},"o":{"a":0,"k":100},"r":1,"nm":"f"},{"ty":"tr","p":{"a":0,"k":[0,0]},"a":{"a":0,"k":[0,0]},"s":{"a":0,"k":[100,100]},"r":{"a":0,"k":0},"o":{"a":0,"k":100},"sk":{"a":0,"k":0},"sa":{"a":0,"k":0}}],"nm":"g"}],"ip":0,"op":30,"st":0,"bm":0}]}',
        index, color[1], color[2], color[3])
    return gzip_stored(json)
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
    if not (os.isfile(file) and io.readfile(file, {encoding = "binary"}) == content) then
        io.writefile(file, content, {encoding = "binary"})
    end
end

function manifest(projectdir)
    local entries = {}
    local text = io.readfile(path.join(projectdir, "demo", "media", "manifest.tsv"))
    for file, width, height, pool in text:gmatch("([^\t\n]+)\t(%d+)\t(%d+)\t(%a+)") do
        entries[#entries + 1] = {file = file, width = tonumber(width), height = tonumber(height), pool = pool}
    end
    return entries
end

function generate(projectdir, outdir)
    local source = path.join(projectdir, "demo", "media")
    for _, image in ipairs(manifest(projectdir)) do
        write_if_changed(path.join(outdir, image.file), io.readfile(path.join(source, image.file), {encoding = "binary"}))
    end
    for index = 1, 3 do
        write_if_changed(path.join(outdir, string.format("sticker_%d.tgs", index)), tgs(index))
    end
    write_if_changed(path.join(outdir, "itinerary.txt"), itinerary())
end
