-- gbxmodel (mod2) -> rwmodel (mod3), to have test tags before the 3ds Max exporter exists.
--   luajit run.lua converters.gbxmodel_to_rwmodel convert <in.gbxmodel> [out.rwmodel] [radius]
local tagDefs = require "tags.tag_defs"
local tagReader = require "tags.tag_reader"
local tagWriter = require "tags.tag_writer"
local tagElements = require "tags.tag_elements"
local packed = require "importers.shared.packed"

local newElement = tagElements.new

local converter = {}

-- CE measures LODs in pixels on a 480-line screen, 70° horizontal FOV at 4:3
local PIXELS_PER_UNIT = 240 / (math.tan(math.rad(35)) * 0.75)

-- gbxmodel LOD levels, least detailed first: permutation field and cutoff field
local LEVELS = {
    {"super low", "super-low cutoff"},
    {"low", "low detail cutoff"},
    {"medium", "medium detail cutoff"},
    {"high", "high detail cutoff"},
    {"super high", "super-high detail cutoff"}
}

local MAXIMUM_PALETTE_NODES = 64

local defs

-------------------------------------------------------------------------------
-- Geometry
-------------------------------------------------------------------------------

-- Strip -> triangles in the order Direct3D draws them (every other one has its first two swapped)
local function stripToTriangles(strip, vertexCount)
    local order = {}
    for _, t in ipairs(strip) do
        order[#order + 1] = t["vertex0 index"] % 65536
        order[#order + 1] = t["vertex1 index"] % 65536
        order[#order + 1] = t["vertex2 index"] % 65536
    end
    local triangles = {}
    for i = 1, #order - 2 do
        local a, b, c = order[i], order[i + 1], order[i + 2]
        if i % 2 == 0 then
            a, b = b, a
        end
        local degenerate = a == b or b == c or a == c
        if not degenerate and a < vertexCount and b < vertexCount and c < vertexCount then
            triangles[#triangles + 1] = {a, b, c}
        end
    end
    return triangles
end

-- One part's vertices as { position, normal, binormal, tangent, uv, nodes = {global...}, weights }
local function partVertices(part)
    local result = {}
    local uncompressed = part["uncompressed vertices"]
    if #uncompressed > 0 then
        local localNodes = {}
        local nodeTable = part["local_node_table"] or {}
        for i = 1, math.min(part["num_nodes"] or 0, #nodeTable) do
            localNodes[i] = nodeTable[i]["node index"]
        end
        -- local index -> global node; without a table indices are already global
        local function globalNode(index)
            if #localNodes == 0 then
                return index
            end
            return localNodes[index + 1] or -1
        end
        for _, v in ipairs(uncompressed) do
            result[#result + 1] = {
                position = v["position"],
                normal = v["normal"],
                binormal = v["binormal"],
                tangent = v["tangent"],
                uv = v["texture coords"],
                nodes = {globalNode(v["node0 index"]), v["node1 index"] >= 0 and globalNode(v["node1 index"]) or -1},
                weights = {v["node0 weight"], v["node1 weight"]}
            }
        end
    else
        for _, v in ipairs(part["compressed vertices"]) do
            local weight = math.max(0, math.min(1, v["node0 weight[16-bit]"] / 32767))
            result[#result + 1] = {
                position = v["position"],
                normal = {packed.decompressNormal(v["normal[11.11.10-bit]"])},
                binormal = {packed.decompressNormal(v["binormal[11.11.10-bit]"])},
                tangent = {packed.decompressNormal(v["tangent[11.11.10-bit]"])},
                uv = {v["texture coordinate u[16-bit]"] / 32767, v["texture coordinate v[16-bit]"] / 32767},
                nodes = {math.floor(v["node0 index(x3)"] / 3), math.floor(v["node1 index(x3)"] / 3)},
                weights = {weight, 1 - weight}
            }
        end
    end
    return result
end

-- Exact position and weights as text: vertices of a geometry with the same key are one 3ds Max
-- vertex (same spot but other weights are separate pieces, they stay apart)
local function weldKey(p, slots)
    local weights = {}
    for i, slot in ipairs(slots) do
        weights[i] = ("%d:%.9g"):format(slot[1], slot[2])
    end
    table.sort(weights)
    return ("%.9g %.9g %.9g|%s"):format(p[1], p[2], p[3], table.concat(weights, " "))
end

-- A gbxmodel part as an rwmodel part. meshIndex: weld key -> mesh vertex index of the geometry
local function convertPart(part, nodeCount, structs, meshIndex, stats)
    local vertices = partVertices(part)
    local palette, paletteOf = {}, {}
    local nodeWeight = {} -- global node -> summed weight, for the centroid nodes
    local centroid = {0, 0, 0}

    local outVertices = {}
    for _, v in ipairs(vertices) do
        -- Valid nodes with weight, a node named twice gets both weights
        local slots, slotOf = {}, {}
        for i = 1, 2 do
            local node, weight = v.nodes[i], v.weights[i]
            if node >= 0 and node < nodeCount and weight > 0 then
                if slotOf[node] then
                    slots[slotOf[node]][2] = slots[slotOf[node]][2] + weight
                else
                    slots[#slots + 1] = {node, weight}
                    slotOf[node] = #slots
                end
            end
        end
        if #slots == 0 then
            slots[1] = {0, 1}
            stats.unweighted = stats.unweighted + 1
        end

        local values = {
            ["position"] = v.position,
            ["normal"] = v.normal,
            ["binormal"] = v.binormal,
            ["tangent"] = v.tangent,
            ["texture coords"] = v.uv,
            ["node0 index"] = -1,
            ["node1 index"] = -1,
            ["node2 index"] = -1,
            ["node3 index"] = -1
        }
        for i, slot in ipairs(slots) do
            local node, weight = slot[1], slot[2]
            if not paletteOf[node] then
                palette[#palette + 1] = node
                paletteOf[node] = #palette - 1
            end
            values["node" .. (i - 1) .. " index"] = paletteOf[node]
            values["node" .. (i - 1) .. " weight"] = weight
            nodeWeight[node] = (nodeWeight[node] or 0) + weight
        end

        local key = weldKey(v.position, slots)
        if not meshIndex[key] then
            meshIndex.count = meshIndex.count + 1
            meshIndex[key] = meshIndex.count - 1
        end
        values["mesh vertex index"] = meshIndex[key]

        for i = 1, 3 do
            centroid[i] = centroid[i] + v.position[i]
        end
        outVertices[#outVertices + 1] = newElement(structs.vertex, values)
    end
    if #palette > MAXIMUM_PALETTE_NODES then
        error(("a part uses %d nodes (the most is %d)"):format(#palette, MAXIMUM_PALETTE_NODES), 0)
    end

    local outTriangles = {}
    for _, t in ipairs(stripToTriangles(part["triangles"], #vertices)) do
        outTriangles[#outTriangles + 1] = newElement(structs.triangle, {
            ["vertex0 index"] = t[1],
            ["vertex1 index"] = t[2],
            ["vertex2 index"] = t[3],
            ["smoothing groups"] = 1
        })
    end

    -- Centroid nodes: the two with the most weight, as tool.exe makes them
    local ranked = {}
    for node, weight in pairs(nodeWeight) do
        ranked[#ranked + 1] = {node, weight}
    end
    table.sort(ranked, function(a, b)
        return a[2] > b[2] or (a[2] == b[2] and a[1] < b[1])
    end)
    local first, second = ranked[1] or {0, 1}, ranked[2]
    local total = first[2] + (second and second[2] or 0)
    if #vertices > 0 then
        for i = 1, 3 do
            centroid[i] = centroid[i] / #vertices
        end
    end

    local outPalette = {}
    for _, node in ipairs(palette) do
        outPalette[#outPalette + 1] = newElement(structs.palette, {["node index"] = node})
    end

    stats.parts = stats.parts + 1
    stats.vertices = stats.vertices + #outVertices
    stats.triangles = stats.triangles + #outTriangles
    stats.maxPalette = math.max(stats.maxPalette, #palette)

    return newElement(structs.part, {
        ["shader index"] = part["shader index"],
        ["centroid primary node"] = first[1],
        ["centroid secondary node"] = second and second[1] or -1,
        ["centroid primary weight"] = total > 0 and first[2] / total or 1,
        ["centroid secondary weight"] = (second and total > 0) and second[2] / total or 0,
        ["centroid"] = centroid,
        ["node palette"] = outPalette,
        ["vertices"] = outVertices,
        ["triangles"] = outTriangles
    })
end

-------------------------------------------------------------------------------
-- LODs
-------------------------------------------------------------------------------

-- Center and radius of a sphere around every vertex of the model
local function modelSphere(gbx)
    local low, high = {math.huge, math.huge, math.huge}, {-math.huge, -math.huge, -math.huge}
    local points = {}
    for _, geometry in ipairs(gbx["geometries"]) do
        for _, part in ipairs(geometry["parts"]) do
            for _, v in ipairs(partVertices(part)) do
                points[#points + 1] = v.position
                for i = 1, 3 do
                    low[i] = math.min(low[i], v.position[i])
                    high[i] = math.max(high[i], v.position[i])
                end
            end
        end
    end
    if #points == 0 then
        return {0, 0, 0}, 0
    end
    local center = {(low[1] + high[1]) / 2, (low[2] + high[2]) / 2, (low[3] + high[3]) / 2}
    local radius = 0
    for _, p in ipairs(points) do
        local dx, dy, dz = p[1] - center[1], p[2] - center[2], p[3] - center[3]
        radius = math.max(radius, math.sqrt(dx * dx + dy * dy + dz * dz))
    end
    return center, radius
end

-- Pixel cutoff -> world units from the camera to the sphere's surface (math.huge for 0 pixels)
local function cutoffDistance(pixels, radius)
    if pixels <= 0 then
        return math.huge
    end
    return math.max(0, PIXELS_PER_UNIT * 2 * radius / pixels - radius)
end

-- The levels CE can choose, most detailed first: { level, start distance }.
-- Level L is drawn while the sphere is at least cutoff[L] pixels and smaller than every higher cutoff.
local function usedLevels(gbx, radius)
    local cutoffs = {}
    for level, names in ipairs(LEVELS) do
        cutoffs[level] = gbx[names[2]]
    end
    local result = {}
    local start = 0
    for level = #LEVELS, 1, -1 do
        local stop = level > 1 and cutoffDistance(cutoffs[level], radius) or math.huge
        if start < stop then
            result[#result + 1] = {level = level, start = start}
        end
        start = math.max(start, stop)
        if start == math.huge then
            break
        end
    end
    return result, cutoffDistance(cutoffs[1], radius)
end

-- Drops a level when every permutation draws the same geometry as in the level before it
local function mergeLevels(gbx, levels)
    local result = {}
    for _, entry in ipairs(levels) do
        local previous = result[#result]
        local same = previous ~= nil
        if previous then
            for _, region in ipairs(gbx["regions"]) do
                for _, permutation in ipairs(region["permutations"]) do
                    if permutation[LEVELS[entry.level][1]] ~= permutation[LEVELS[previous.level][1]] then
                        same = false
                    end
                end
            end
        end
        if not same then
            result[#result + 1] = entry
        end
    end
    return result
end

-------------------------------------------------------------------------------
-- Conversion
-------------------------------------------------------------------------------

-- gbxmodel root (as tag_reader returns it) -> rwmodel root, and a summary.
-- radius: the object's bounding radius for the LODs (nil: a sphere around the vertices)
local function convertRoot(gbx, radius)
    local structs = tagElements.rwmodelStructs(defs)
    local rootS = structs.root
    local stats = {parts = 0, vertices = 0, triangles = 0, maxPalette = 0, unweighted = 0}

    local uScale, vScale = gbx["base map u-scale"], gbx["base map v-scale"]
    local root = newElement(rootS, {
        ["node list checksum"] = gbx["node list checksum"],
        ["base map u-scale"] = uScale,
        ["base map v-scale"] = vScale
    })

    -- LODs
    if not radius then
        local _
        _, radius = modelSphere(gbx)
    end
    local levels, cull = usedLevels(gbx, radius)
    levels = mergeLevels(gbx, levels)
    for _, entry in ipairs(levels) do
        root["lods"][#root["lods"] + 1] = newElement(structs.lod, {["start distance"] = entry.start})
    end
    root["cull distance"] = cull == math.huge and 0 or cull

    -- Nodes
    for _, node in ipairs(gbx["nodes"]) do
        root["nodes"][#root["nodes"] + 1] = newElement(structs.node, {
            ["name"] = node["name"],
            ["next sibling node index"] = node["next sibling node index"],
            ["first child node index"] = node["first child node index"],
            ["parent node index"] = node["parent node index"],
            ["default translation"] = node["default translation"],
            ["default rotation"] = node["default rotation"],
            ["node distance from parent"] = node["node distance from parent"]
        })
    end

    -- Markers: the tag keeps them on permutations, an extracted tag on the model
    local markerOf = {}
    local function addInstance(name, values)
        local marker = markerOf[name]
        if not marker then
            marker = newElement(structs.marker, {["name"] = name})
            root["markers"][#root["markers"] + 1] = marker
            markerOf[name] = marker
        end
        marker["instances"][#marker["instances"] + 1] = newElement(structs.instance, values)
    end
    for _, marker in ipairs(gbx["markers"]) do
        for _, instance in ipairs(marker["instances"]) do
            addInstance(marker["name"], {
                ["region index"] = instance["region index"] % 256,
                ["permutation index"] = instance["permutation index"] % 256,
                ["node index"] = instance["node index"] % 256,
                ["translation"] = instance["translation"],
                ["rotation"] = instance["rotation"]
            })
        end
    end

    -- Regions and permutations
    for regionIndex, region in ipairs(gbx["regions"]) do
        local outRegion = newElement(structs.region, {["name"] = region["name"]})
        for permutationIndex, permutation in ipairs(region["permutations"]) do
            local lodGeometries = {}
            for _, entry in ipairs(levels) do
                lodGeometries[#lodGeometries + 1] = newElement(structs.permutationLod, {
                    ["geometry"] = permutation[LEVELS[entry.level][1]]
                })
            end
            outRegion["permutations"][#outRegion["permutations"] + 1] =
                newElement(structs.permutation, {
                    ["name"] = permutation["name"],
                    ["flags"] = permutation["flags"],
                    ["lod geometries"] = lodGeometries
                })
            for _, marker in ipairs(permutation["markers"]) do
                addInstance(marker["name"], {
                    ["region index"] = regionIndex - 1,
                    ["permutation index"] = permutationIndex - 1,
                    ["node index"] = marker["node index"],
                    ["translation"] = marker["translation"],
                    ["rotation"] = marker["rotation"]
                })
            end
        end
        root["regions"][#root["regions"] + 1] = outRegion
    end

    -- Geometries
    for _, geometry in ipairs(gbx["geometries"]) do
        local meshIndex = {count = 0}
        local outGeometry = newElement(structs.geometry)
        for _, part in ipairs(geometry["parts"]) do
            outGeometry["parts"][#outGeometry["parts"] + 1] =
                convertPart(part, #gbx["nodes"], structs, meshIndex, stats)
        end
        root["geometries"][#root["geometries"] + 1] = outGeometry
    end

    -- Shaders
    for _, shader in ipairs(gbx["shaders"]) do
        root["shaders"][#root["shaders"] + 1] = newElement(structs.shader, {
            ["shader"] = shader["shader"],
            ["permutation"] = shader["permutation"]
        })
    end

    stats.radius = radius
    stats.levels = levels
    return root, stats
end

-- Reads a gbxmodel tag and writes it as an rwmodel tag (outPath: same name, .rwmodel).
-- radius: the object tag's bounding radius, for the LOD distances (optional)
function converter.convert(inPath, outPath, radius)
    assert(inPath, "usage: convert <in.gbxmodel> [out.rwmodel] [bounding radius]")
    if not outPath or outPath == "" then
        outPath = inPath:gsub("%.[^.\\/]*$", "") .. ".rwmodel"
    end
    radius = tonumber(radius)
    defs = tagDefs.open()
    local tag = tagReader.readFile(defs, inPath)
    if tag.fourcc ~= "mod2" then
        error(("'%s' is a %s tag, not a gbxmodel"):format(inPath, tag.group), 0)
    end
    local root, stats = convertRoot(tag.root, radius)
    tagWriter.writeFile(defs, "rwmodel", root, outPath)

    print(("rwmodel written: %s"):format(outPath))
    print(("  %d nodes, %d regions, %d markers, %d geometries, %d parts, %d vertices, %d triangles"):format(
        #root["nodes"], #root["regions"], #root["markers"], #root["geometries"], stats.parts,
        stats.vertices, stats.triangles))
    print(("  most nodes in one part: %d"):format(stats.maxPalette))
    local lodText = {}
    for i, entry in ipairs(stats.levels) do
        lodText[i] = ("%s from %.2f"):format(LEVELS[entry.level][1], root["lods"][i]["start distance"])
    end
    print(("  LODs (world units, radius %.3f): %s; cull %s"):format(stats.radius,
        table.concat(lodText, ", "), root["cull distance"] > 0 and ("%.2f"):format(root["cull distance"]) or "never"))
    if stats.unweighted > 0 then
        print(("  %d vertices had no node weight and were given node 0"):format(stats.unweighted))
    end
    defs = nil
end

return converter
