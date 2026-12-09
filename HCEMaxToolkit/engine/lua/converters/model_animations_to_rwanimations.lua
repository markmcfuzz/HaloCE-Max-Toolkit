-- model_animations (antr) -> rwanimations (ant2), to have test tags before the 3ds Max compiler.
--   luajit run.lua converters.model_animations_to_rwanimations convert <in.model_animations> [out.rwanimations]
-- The graph is copied as it is; only the animations change (256-bit node flags, short foot
-- frames, frames always uncompressed).
local bit = require "bit"
local ffi = require "ffi"
local tagDefs = require "tags.tag_defs"
local tagReader = require "tags.tag_reader"
local tagWriter = require "tags.tag_writer"
local tagElements = require "tags.tag_elements"
local modelAnimations = require "importers.model_animations"

local band, lshift, rshift = bit.band, bit.lshift, bit.rshift

local converter = {}

local FLAG_ARRAYS = {"node trans. flag data", "node rotation flag data", "node scale flag data"}
local COMPRESSED_BIT = 1

-- Bytes of a data field read by tag_reader
local function dataOf(tag, data)
    return tag.bytes:sub(data.offset + 1, data.offset + data.size)
end

-------------------------------------------------------------------------------
-- Uncompressed frames from decoded poses (for animations that only have compressed data)
-------------------------------------------------------------------------------

-- Big-endian writer into a growing buffer
local function newBuffer()
    local parts, scratch = {}, ffi.new("union { float f; uint32_t u; }")
    local b = {}
    function b.i16(v)
        v = band(v, 0xFFFF)
        parts[#parts + 1] = string.char(rshift(v, 8), band(v, 0xFF))
    end
    function b.float(v)
        scratch.f = v
        local u = scratch.u
        parts[#parts + 1] = string.char(band(rshift(u, 24), 0xFF), band(rshift(u, 16), 0xFF),
            band(rshift(u, 8), 0xFF), band(u, 0xFF))
    end
    function b.bytes()
        return table.concat(parts)
    end
    return b
end

local function flagSet(words, node)
    return band(words[rshift(node, 5) + 1], lshift(1, band(node, 31))) ~= 0
end

-- One node's rotation, translation and scale (each only when its flag says so)
local function writePose(buffer, pose, rot, trans, scale)
    if rot then
        for c = 1, 4 do
            local v = math.floor(pose.rot[c] * 32767 + (pose.rot[c] >= 0 and 0.5 or -0.5))
            buffer.i16(math.max(-32767, math.min(32767, v)))
        end
    end
    if trans then
        for c = 1, 3 do
            buffer.float(pose.trans[c] / 100)
        end
    end
    if scale then
        buffer.float(pose.scale)
    end
end

-- default data and frame data of a compressed animation, from its decoded poses (the same values
-- the game reads each frame). The animated nodes stay the ones of its flags.
local function framesFromPoses(tag, animation, flags)
    local frames = modelAnimations.framePoses(tag, animation)
    local nodeCount = animation["node count"]
    local defaults, data = newBuffer(), newBuffer()
    local first = frames[1]
    for node = 0, nodeCount - 1 do
        local pose = first and first[node + 1] or {rot = {0, 0, 0, 1}, trans = {0, 0, 0}, scale = 1}
        writePose(defaults, pose, not flagSet(flags[2], node), not flagSet(flags[1], node),
            not flagSet(flags[3], node))
    end
    for _, frame in ipairs(frames) do
        for node = 0, nodeCount - 1 do
            writePose(data, frame[node + 1], flagSet(flags[2], node), flagSet(flags[1], node),
                flagSet(flags[3], node))
        end
    end
    return defaults.bytes(), data.bytes()
end

-------------------------------------------------------------------------------
-- Animations
-------------------------------------------------------------------------------

-- The frames of an antr animation without compression: an uncompressed copy is kept before the
-- compressed block by tool.exe; without it they are decoded. Returns default data, frame data
-- and whether they were decoded
function converter.uncompressedFrames(tag, animation, flags, forceDecode)
    local frameData = animation["frame data"]
    if band(animation["flags"], COMPRESSED_BIT) == 0 then
        return dataOf(tag, animation["default data"]), dataOf(tag, frameData), false
    end
    local plainSize = animation["offset to compressed data"]
    if plainSize > 0 and not forceDecode then
        return dataOf(tag, animation["default data"]), dataOf(tag, frameData):sub(1, plainSize), false
    end
    local ok, defaults, data = pcall(framesFromPoses, tag, animation, flags)
    if not ok then
        error(("animation '%s': its compressed frames could not be read (%s)"):format(animation["name"],
            tostring(defaults)), 0)
    end
    return defaults, data, true
end

local function convertAnimation(tag, animation, animationStruct, forceDecode)
    local values = {}
    for _, field in ipairs(animationStruct.fields) do
        local old = animation[field.key]
        if old ~= nil and field.readAs ~= tagDefs.readAs.data and field.readAs ~= tagDefs.readAs.array then
            values[field.key] = old
        end
    end
    -- 2 flag words of the antr -> 8; the flags of the three arrays as plain word lists
    local flags = {}
    for i, key in ipairs(FLAG_ARRAYS) do
        local words, array = {}, {}
        for w = 1, 8 do
            words[w] = w <= 2 and animation[key][w]["field_0"] or 0
            array[w] = {["field_0"] = words[w]}
        end
        flags[i] = words
        values[key] = array
    end
    local defaults, frames, decoded = converter.uncompressedFrames(tag, animation, flags, forceDecode)
    values["flags"] = band(animation["flags"], bit.bnot(COMPRESSED_BIT))
    values["frame info"] = dataOf(tag, animation["frame info"])
    values["default data"] = defaults
    values["frame data"] = frames
    if decoded then
        -- The decoded frames have every node in the same format as the uncompressed ones
        local size = 0
        for node = 0, animation["node count"] - 1 do
            size = size + (flagSet(flags[2], node) and 8 or 0) + (flagSet(flags[1], node) and 12 or 0) +
                       (flagSet(flags[3], node) and 4 or 0)
        end
        values["frame size"] = size
    end
    return tagElements.new(animationStruct, values), decoded
end

-- Reads an antr tag and writes it as an ant2 tag (outPath: same name, .rwanimations)
function converter.convert(inPath, outPath, forceDecode)
    assert(inPath, "usage: convert <in.model_animations> [out.rwanimations]")
    if not outPath or outPath == "" then
        outPath = inPath:gsub("%.[^.\\/]*$", "") .. ".rwanimations"
    end
    local defs = tagDefs.open()
    local tag = tagReader.readFile(defs, inPath)
    if tag.fourcc ~= "antr" then
        error(("'%s' is a %s tag, not a model_animations"):format(inPath, tag.group), 0)
    end
    local root = tag.root
    local animationStruct = tagElements.blockOf(defs, defs:rootStruct(defs:group("rwanimations")), "animations")
    local animations, decodedCount, compressedCount = {}, 0, 0
    for i, animation in ipairs(root["animations"]) do
        if band(animation["flags"], COMPRESSED_BIT) ~= 0 then
            compressedCount = compressedCount + 1
        end
        local converted, decoded = convertAnimation(tag, animation, animationStruct, forceDecode == "decode")
        animations[i] = converted
        if decoded then
            decodedCount = decodedCount + 1
        end
    end
    -- Everything else is the same in both tags
    root["animations"] = animations
    tagWriter.writeFile(defs, "rwanimations", root, outPath)

    print(("rwanimations written: %s"):format(outPath))
    print(("  %d nodes, %d animations (%d were compressed, %d of them decoded)"):format(#root["nodes"],
        #animations, compressedCount, decodedCount))
end

return converter
