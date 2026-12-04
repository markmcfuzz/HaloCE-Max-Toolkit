-- 3D noise map of a bitmap tag -> square atlas of its slices (shader_transparent_plasma):
--   run.lua formats.noise_atlas build <bitmap tag> <out.png> <out.bin>
local ffi = require "ffi"
local bit = require "bit"
local tagDefs = require "tags.tag_defs"
local tagReader = require "tags.tag_reader"
local maxbin = require "bridge.maxbin"

local band, bxor, rshift, bnot = bit.band, bit.bxor, bit.rshift, bit.bnot

local noiseAtlas = {}

-- Formats it decodes (format enum of the bitmap data block): alpha byte or 255
local formats = {
    [10] = {alpha = false}, -- x8r8g8b8
    [11] = {alpha = true} -- a8r8g8b8
}

-------------------------------------------------------------------------------
-- PNG (deflate without compression: stored blocks, as LuaJIT has no zlib)
-------------------------------------------------------------------------------

local crcTable = {}
for n = 0, 255 do
    local c = n
    for _ = 1, 8 do
        if band(c, 1) == 1 then
            c = bxor(0xEDB88320, rshift(c, 1))
        else
            c = rshift(c, 1)
        end
    end
    crcTable[n] = c
end

local function crc32(text)
    local c = bnot(0)
    for i = 1, #text do
        c = bxor(crcTable[band(bxor(c, text:byte(i)), 0xFF)], rshift(c, 8))
    end
    return bnot(c)
end

local function adler32(p, size)
    local a, b = 1, 0
    for i = 0, size - 1 do
        a = (a + p[i]) % 65521
        b = (b + a) % 65521
    end
    return b * 65536 + a
end

local function be32(v)
    v = v % 4294967296
    return string.char(math.floor(v / 16777216) % 256, math.floor(v / 65536) % 256,
                       math.floor(v / 256) % 256, v % 256)
end

local function chunk(kind, data)
    return be32(#data) .. kind .. data .. be32(crc32(kind .. data))
end

-- RGBA 8-bit PNG; rows: the image with a filter byte (0) before each row
local function writePng(path, width, height, rows, size)
    local parts = {string.char(0x78, 0x01)}
    local at = 0
    while at < size do
        local n = math.min(65535, size - at)
        local last = (at + n == size) and 1 or 0
        parts[#parts + 1] = string.char(last, n % 256, math.floor(n / 256), (65535 - n) % 256,
                                        math.floor((65535 - n) / 256))
        parts[#parts + 1] = ffi.string(rows + at, n)
        at = at + n
    end
    parts[#parts + 1] = be32(adler32(rows, size))
    local header = be32(width) .. be32(height) .. string.char(8, 6, 0, 0, 0)
    local file = assert(io.open(path, "wb"))
    file:write("\137PNG\r\n\26\n", chunk("IHDR", header), chunk("IDAT", table.concat(parts)),
               chunk("IEND", ""))
    file:close()
end

-------------------------------------------------------------------------------

-- Slice z of the volume in cell (z % cols, z / cols) of (w+2)x(h+2), with a 1 texel border
-- that repeats the opposite edge. Extra cells stay transparent black
local function writeAtlas(path, source, w, h, depth, cols, hasAlpha)
    local rowsCount = math.ceil(depth / cols)
    local cw, ch = w + 2, h + 2
    local width, height = cols * cw, rowsCount * ch
    local stride = 1 + width * 4
    local size = stride * height
    local out = ffi.new("uint8_t[?]", size)
    for z = 0, depth - 1 do
        local left, top = (z % cols) * cw, math.floor(z / cols) * ch
        for j = 0, ch - 1 do
            local sy = (j - 1) % h
            local to = (top + j) * stride + 1 + left * 4
            for i = 0, cw - 1 do
                local from = (((z * h) + sy) * w + (i - 1) % w) * 4
                out[to] = source[from + 2]
                out[to + 1] = source[from + 1]
                out[to + 2] = source[from]
                out[to + 3] = hasAlpha and source[from + 3] or 255
                to = to + 4
            end
        end
    end
    writePng(path, width, height, out, size)
    return width, height
end

-- info.bin ("noiseAtlas" v1): slice count, atlas columns (0 = no atlas), slice width, height
local function writeInfo(path, depth, cols, w, h)
    local output = maxbin.open(path, "noiseAtlas", 1)
    output:ints({depth, cols, w, h})
    output:close()
end

function noiseAtlas.build(tagPath, pngPath, infoPath)
    if not (tagPath and pngPath and infoPath) then
        error("usage: run.lua formats.noise_atlas build <bitmap tag> <out.png> <out.bin>", 0)
    end
    local tag = tagReader.readFile(tagDefs.open(), tagPath)
    if tag.group ~= "bitmap" then
        error("not a bitmap tag", 0)
    end
    local data = tag.root["bitmaps"][1]
    if not data then
        error("bitmap tag has no bitmaps", 0)
    end
    local w, h, depth = data["width"], data["height"], data["depth"]
    local format = formats[data["format"]]
    if depth <= 1 then
        writeInfo(infoPath, 1, 0, w, h)
        return
    end
    local pixels = tag.root["processed pixel data"]
    local start = data["pixels offset"]
    if not format or start + w * h * depth * 4 > pixels.size then
        print(("Noise map: format %d not decoded, no atlas"):format(data["format"]))
        writeInfo(infoPath, depth, 0, w, h)
        return
    end
    local cols = math.ceil(math.sqrt(depth))
    local source = ffi.cast("const uint8_t*", tag.bytes) + pixels.offset + start
    local width, height = writeAtlas(pngPath, source, w, h, depth, cols, format.alpha)
    writeInfo(infoPath, depth, cols, w, h)
    print(("Noise map: %d slices of %dx%d, atlas %dx%d"):format(depth, w, h, width, height))
end

return noiseAtlas
