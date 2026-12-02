-- Bitmap plate with cubemap sequences -> one image with their T crosses stacked (shader_surface):
--   run.lua formats.cubemap_plate convert <plate.bin> <out.tga>
local ffi = require "ffi"
local maxbin = require "bridge.maxbin"

local cubemapPlate = {}

local maxTextureSize = 16384

-- Faces in sequence order: their cell in the T, and the source pixel of a cell pixel (i, j)
local faceCells = {
    {col = 0, row = 1, source = function(i, j, m) return j, m - i end}, -- back
    {col = 1, row = 1, source = function(i, j, m) return m - i, m - j end}, -- right
    {col = 2, row = 1, source = function(i, j, m) return m - j, i end}, -- front
    {col = 3, row = 1, source = function(i, j) return i, j end}, -- left
    {col = 0, row = 0, source = function(i, j, m) return j, m - i end}, -- up
    {col = 0, row = 2, source = function(i, j, m) return j, m - i end} -- down
}

-- plate.bin ("cubemapPlate" v1): width, height, then RGB bytes from the top row
local function readPlate(path)
    local input = maxbin.readFile(path, "cubemapPlate", 1)
    local width, height = input:int(), input:int()
    if input.size - input.pos ~= width * height * 3 then
        error("cubemap plate: wrong amount of pixels", 0)
    end
    return {input = input, width = width, height = height, pixels = input.p + input.pos}
end

local function colorAt(plate, x, y)
    local at = (y * plate.width + x) * 3
    local p = plate.pixels
    return p[at] * 65536 + p[at + 1] * 256 + p[at + 2]
end

-- Ranges {first, last} of from..to where hasContent is true
local function contentRuns(from, to, hasContent)
    local runs, first = {}, nil
    for i = from, to do
        if hasContent(i) then
            first = first or i
        elseif first then
            runs[#runs + 1] = {first, i - 1}
            first = nil
        end
    end
    if first then
        runs[#runs + 1] = {first, to}
    end
    return runs
end

-- Faces in reading order. The first 3 pixels of row 0 are the plate's key colors:
-- background, sequence divider and dummy space. Lines of only those separate the faces
local function findFaces(plate)
    local width, height = plate.width, plate.height
    if width < 3 or height < 2 then
        error("cubemap plate: image too small", 0)
    end
    local keys = {
        [colorAt(plate, 0, 0)] = true,
        [colorAt(plate, 1, 0)] = true,
        [colorAt(plate, 2, 0)] = true
    }
    local faces = {}
    local rowRuns = contentRuns(1, height - 1, function(y)
        for x = 0, width - 1 do
            if not keys[colorAt(plate, x, y)] then
                return true
            end
        end
        return false
    end)
    for _, rows in ipairs(rowRuns) do
        local colRuns = contentRuns(0, width - 1, function(x)
            for y = rows[1], rows[2] do
                if not keys[colorAt(plate, x, y)] then
                    return true
                end
            end
            return false
        end)
        for _, cols in ipairs(colRuns) do
            faces[#faces + 1] = {
                x = cols[1],
                y = rows[1],
                width = cols[2] - cols[1] + 1,
                height = rows[2] - rows[1] + 1
            }
        end
    end
    return faces
end

-- Side of the faces; errors unless they are whole cubemaps of equal square faces
local function checkFaces(faces)
    if #faces == 0 or #faces % 6 ~= 0 then
        error(("cubemap plate: %d faces, not groups of 6"):format(#faces), 0)
    end
    local side = faces[1].width
    for _, face in ipairs(faces) do
        if face.width ~= side or face.height ~= side then
            error(("cubemap plate: a face is %dx%d, expected %dx%d"):format(face.width, face.height, side, side), 0)
        end
    end
    return side
end

-- Side that fits the viewport: halved until the stack is within DirectX 11's 16384 limit
local function viewportSide(side, count)
    while side > 1 and (side * 4 > maxTextureSize or side * 3 * count > maxTextureSize) do
        side = math.floor(side / 2)
    end
    return side
end

-- RGB of a face at newSide x newSide; each pixel averages the source pixels it covers
local function shrinkFace(plate, face, side, newSide)
    local out = ffi.new("uint8_t[?]", newSide * newSide * 3)
    local source = plate.pixels
    for y = 0, newSide - 1 do
        local y0, y1 = math.floor(y * side / newSide), math.floor((y + 1) * side / newSide) - 1
        for x = 0, newSide - 1 do
            local x0, x1 = math.floor(x * side / newSide), math.floor((x + 1) * side / newSide) - 1
            local r, g, b = 0, 0, 0
            for sy = y0, y1 do
                local at = ((face.y + sy) * plate.width + face.x + x0) * 3
                for _ = x0, x1 do
                    r, g, b = r + source[at], g + source[at + 1], b + source[at + 2]
                    at = at + 3
                end
            end
            local samples = (x1 - x0 + 1) * (y1 - y0 + 1)
            local to = (y * newSide + x) * 3
            out[to] = math.floor(r / samples + 0.5)
            out[to + 1] = math.floor(g / samples + 0.5)
            out[to + 2] = math.floor(b / samples + 0.5)
        end
    end
    return out
end

-- 24-bit TGA with its origin at the top left (descriptor 0x20); empty cells are black
local function writeStack(plate, faces, faceSide, path)
    local count = #faces / 6
    local side = viewportSide(faceSide, count)
    local width, height = side * 4, side * 3 * count
    local out = ffi.new("uint8_t[?]", width * height * 3)
    local m = side - 1
    for index, face in ipairs(faces) do
        local cube = math.floor((index - 1) / 6)
        local cell = faceCells[(index - 1) % 6 + 1]
        local left, top = cell.col * side, (cube * 3 + cell.row) * side
        local source, stride, base = plate.pixels, plate.width, face.y * plate.width + face.x
        if side ~= faceSide then
            source, stride, base = shrinkFace(plate, face, faceSide, side), side, 0
        end
        for j = 0, m do
            for i = 0, m do
                local sx, sy = cell.source(i, j, m)
                local from = (base + sy * stride + sx) * 3
                local to = ((top + j) * width + left + i) * 3
                out[to] = source[from + 2]
                out[to + 1] = source[from + 1]
                out[to + 2] = source[from]
            end
        end
    end
    local header = string.char(0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        width % 256, math.floor(width / 256), height % 256, math.floor(height / 256), 24, 0x20)
    local file = assert(io.open(path, "wb"))
    file:write(header, ffi.string(out, width * height * 3))
    file:close()
    return count, side, width, height
end

function cubemapPlate.convert(inPath, outPath)
    local plate = readPlate(inPath)
    local faces = findFaces(plate)
    local side = checkFaces(faces)
    local count, shownSide, width, height = writeStack(plate, faces, side, outPath)
    print(("Cubemap sequence: %d cubemaps of %d px faces, %dx%d"):format(count, side, width, height))
    if shownSide ~= side then
        print(("Viewport copy reduced to %d px faces (the tag and the bitmap are not changed)"):format(shownSide))
    end
end

return cubemapPlate
