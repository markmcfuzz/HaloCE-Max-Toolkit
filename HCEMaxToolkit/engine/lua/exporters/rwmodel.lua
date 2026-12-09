-- 3ds Max -> rwmodel: the scene written by builders\tag\rwmodel\export_scene.ms (nodes, markers,
-- materials and meshes). Builds the parts, node palettes, vertices, tangents and LODs.
local tagElements = require "tags.tag_elements"
local jmsMesh = require "formats.jms_mesh"

local newElement = tagElements.new

local rwmodel = {version = 1}

local MAXIMUM_PALETTE_NODES = 64
local MAXIMUM_PART_VERTICES = 65535
local MAXIMUM_INFLUENCES = 4
local LIMITS = {
    nodes = 256,
    regions = 128,
    permutations = 256,
    markers = 256,
    instances = 32767,
    shaders = 1024,
    lods = 8,
    geometries = 32767,
    parts = 256
}

local function check(count, limit, what)
    if count > LIMITS[limit] then
        error(("%s: %d, the most an rwmodel holds is %d"):format(what, count, LIMITS[limit]), 0)
    end
end

-------------------------------------------------------------------------------
-- Reading what Max wrote
-------------------------------------------------------------------------------

local function readFloats(input, count)
    local values = {}
    for i = 1, count do
        values[i] = input:float()
    end
    return values
end

local function readMesh(input)
    local mesh = {name = input:string(), regionSet = input:string(), parent = input:int()}
    local vertexCount = input:int()
    mesh.positions = readFloats(input, vertexCount * 3)
    if input:int() == 1 then
        mesh.skin = {}
        for v = 1, vertexCount do
            local bones, weights = {}, {}
            for k = 1, input:int() do
                bones[k] = input:int()
                weights[k] = input:float()
            end
            mesh.skin[v] = {bones, weights}
        end
    end
    local uvCount = input:int()
    mesh.uvs = readFloats(input, uvCount * 2)
    local faceCount = input:int()
    -- Normals saved in one go (file, count, rotMatrix rows), or per corner with each face
    local saved
    if input:int() == 1 then
        saved = {path = input:string(), count = input:int(), rotMatrix = readFloats(input, 12)}
    end
    mesh.faceCount = faceCount
    mesh.faces, mesh.tvFaces, mesh.materials, mesh.smoothing, mesh.normals = {}, {}, {}, {}, {}
    for f = 0, faceCount - 1 do
        for c = 1, 3 do
            mesh.faces[f * 3 + c] = input:int()
        end
        if uvCount > 0 then
            for c = 1, 3 do
                mesh.tvFaces[f * 3 + c] = input:int()
            end
        end
        mesh.materials[f + 1] = input:int()
        mesh.smoothing[f + 1] = input:int()
        if not saved then
            for k = 1, 9 do
                mesh.normals[f * 9 + k] = input:float()
            end
        end
    end
    if saved then
        mesh.normals = jmsMesh.savedNormals(saved.path, saved.count, faceCount, saved.rotMatrix)
    end
    return mesh
end

local function readScene(input)
    local scene = {scale = input:float()}
    scene.lodStarts = readFloats(input, input:int())
    scene.cullDistance = input:float()
    scene.uvScale = readFloats(input, 2)
    scene.nodes = {}
    for i = 1, input:int() do
        scene.nodes[i] = {
            name = input:string(),
            parent = input:int(),
            firstChild = input:int(),
            nextSibling = input:int(),
            translation = readFloats(input, 3),
            rotation = readFloats(input, 4)
        }
    end
    scene.markers = {}
    for i = 1, input:int() do
        scene.markers[i] = {
            name = input:string(),
            node = input:int(),
            translation = readFloats(input, 3),
            rotation = readFloats(input, 4),
            region = input:string(),
            permutation = input:string()
        }
    end
    scene.materials = {}
    for i = 1, input:int() do
        scene.materials[i] = {name = input:string(), tagFile = input:string(), permutation = input:int()}
    end
    scene.meshes = {}
    for i = 1, input:int() do
        scene.meshes[i] = readMesh(input)
    end
    return scene
end

-------------------------------------------------------------------------------
-- Regions, permutations and LODs from the mesh names
-------------------------------------------------------------------------------

-- "<region> <permutation> lod<N>": the region is the mesh's selection set ("__unnamed" without
-- one), no "lodN" is LOD 0, no permutation left is "base"
local function meshPlace(name, regionSet)
    local words = {}
    for word in name:gmatch("%S+") do
        words[#words + 1] = word
    end
    local lod = 0
    local last = words[#words]
    if last and last:lower():match("^lod%d+$") then
        lod = tonumber(last:sub(4)) or 0
        words[#words] = nil
    end
    local rest = table.concat(words, " ")
    local region = regionSet ~= "" and regionSet or "__unnamed"
    if regionSet ~= "" then
        local prefix = regionSet:lower()
        if rest:lower() == prefix then
            rest = ""
        elseif rest:lower():sub(1, #prefix + 1) == prefix .. " " then
            rest = rest:sub(#prefix + 2)
        end
    end
    return region, rest ~= "" and rest or "base", lod
end

-- Regions and permutations in the order the meshes name them; each permutation keeps its
-- meshes per LOD. Names match without case.
local function collectRegions(meshes)
    local regions, regionOf = {}, {}
    local lodCount = 1
    for _, mesh in ipairs(meshes) do
        local regionName, permutationName, lod = meshPlace(mesh.name, mesh.regionSet)
        if lod >= LIMITS.lods then
            error(("mesh '%s' is lod%d, the most is lod%d"):format(mesh.name, lod, LIMITS.lods - 1), 0)
        end
        lodCount = math.max(lodCount, lod + 1)
        local region = regionOf[regionName:lower()]
        if not region then
            region = {name = regionName, permutations = {}, permutationOf = {}}
            regions[#regions + 1] = region
            regionOf[regionName:lower()] = region
        end
        local permutation = region.permutationOf[permutationName:lower()]
        if not permutation then
            permutation = {name = permutationName, lods = {}}
            region.permutations[#region.permutations + 1] = permutation
            region.permutationOf[permutationName:lower()] = permutation
        end
        permutation.lods[lod + 1] = permutation.lods[lod + 1] or {}
        table.insert(permutation.lods[lod + 1], mesh)
    end
    return regions, regionOf, lodCount
end

-------------------------------------------------------------------------------
-- Geometry
-------------------------------------------------------------------------------

local function dot(a, b)
    return a[1] * b[1] + a[2] * b[2] + a[3] * b[3]
end

local function normalize(a)
    local length = math.sqrt(dot(a, a))
    if length < 1e-12 then
        return nil
    end
    return {a[1] / length, a[2] / length, a[3] / length}
end

-- a without its part along the unit normal n, normalized (nil when nothing is left)
local function perpendicular(a, n)
    local d = dot(a, n)
    return normalize({a[1] - n[1] * d, a[2] - n[2] * d, a[3] - n[3] * d})
end

-- Up to 4 nodes of a Max vertex, strongest first, weights adding up to 1. Without skin: its parent
-- node. Returns the list and whether influences were dropped.
local function vertexInfluences(mesh, v, nodeCount)
    local byNode, list = {}, {}
    local influence = mesh.skin and mesh.skin[v]
    if influence then
        for k = 1, #influence[1] do
            local node, weight = influence[1][k], influence[2][k]
            if node >= 0 and node < nodeCount and weight > 0 then
                if byNode[node] then
                    byNode[node][2] = byNode[node][2] + weight
                else
                    byNode[node] = {node, weight}
                    list[#list + 1] = byNode[node]
                end
            end
        end
    end
    if #list == 0 then
        return {{mesh.parent, 1}}, false
    end
    table.sort(list, function(a, b)
        return a[2] > b[2] or (a[2] == b[2] and a[1] < b[1])
    end)
    local dropped = #list > MAXIMUM_INFLUENCES
    while #list > MAXIMUM_INFLUENCES do
        list[#list] = nil
    end
    local total = 0
    for _, entry in ipairs(list) do
        total = total + entry[2]
    end
    for _, entry in ipairs(list) do
        entry[2] = entry[2] / total
    end
    return list, dropped
end

-- Tangent along U and binormal along V of every vertex, as tool.exe makes them
local function partTangents(part)
    local tangents, binormals = {}, {}
    for i = 1, #part.vertices do
        tangents[i], binormals[i] = {0, 0, 0}, {0, 0, 0}
    end
    for _, t in ipairs(part.triangles) do
        local v0, v1, v2 = part.vertices[t[1] + 1], part.vertices[t[2] + 1], part.vertices[t[3] + 1]
        local p0, p1, p2 = v0.position, v1.position, v2.position
        local e1 = {p1[1] - p0[1], p1[2] - p0[2], p1[3] - p0[3]}
        local e2 = {p2[1] - p0[1], p2[2] - p0[2], p2[3] - p0[3]}
        local du1, dv1 = v1.uv[1] - v0.uv[1], v1.uv[2] - v0.uv[2]
        local du2, dv2 = v2.uv[1] - v0.uv[1], v2.uv[2] - v0.uv[2]
        local d = du1 * dv2 - du2 * dv1
        if math.abs(d) > 1e-12 then
            local r = 1 / d
            for k = 1, 3 do
                local tk = (e1[k] * dv2 - e2[k] * dv1) * r
                local bk = (e2[k] * du1 - e1[k] * du2) * r
                for _, index in ipairs(t) do
                    tangents[index + 1][k] = tangents[index + 1][k] + tk
                    binormals[index + 1][k] = binormals[index + 1][k] + bk
                end
            end
        end
    end
    for i, v in ipairs(part.vertices) do
        local n = v.normal
        -- Without UVs to follow: any two directions at right angles to the normal
        local fallback = perpendicular(math.abs(n[3]) < 0.9 and {0, 0, 1} or {1, 0, 0}, n) or {1, 0, 0}
        v.tangent = perpendicular(tangents[i], n) or fallback
        v.binormal = perpendicular(binormals[i], n) or
                         normalize({n[2] * v.tangent[3] - n[3] * v.tangent[2],
                                    n[3] * v.tangent[1] - n[1] * v.tangent[3],
                                    n[1] * v.tangent[2] - n[2] * v.tangent[1]}) or {0, 1, 0}
    end
end

-- The meshes of one region/permutation/LOD as one geometry: parts by material, a new part when
-- a part would pass 64 nodes or 65535 vertices
local function buildGeometry(meshes, nodeCount, scale, uvScale, structs, stats)
    local influences, meshBase = {}, {}
    local base = 0
    local byMaterial, materialOrder = {}, {}
    for m, mesh in ipairs(meshes) do
        influences[m] = {}
        for v = 1, #mesh.positions / 3 do
            local list, dropped = vertexInfluences(mesh, v, nodeCount)
            influences[m][v] = list
            if dropped then
                stats.dropped = stats.dropped + 1
            end
        end
        meshBase[m] = base
        base = base + #mesh.positions / 3
        for f = 1, mesh.faceCount do
            local material = mesh.materials[f]
            if material < 0 then
                error(("mesh '%s' has faces without a material"):format(mesh.name), 0)
            end
            if not byMaterial[material] then
                byMaterial[material] = {}
                materialOrder[#materialOrder + 1] = material
            end
            table.insert(byMaterial[material], {m, f})
        end
    end

    local parts = {}
    for _, material in ipairs(materialOrder) do
        local part
        local function newPart()
            part = {material = material, palette = {}, paletteOf = {}, vertices = {}, vertexOf = {}, triangles = {}}
            parts[#parts + 1] = part
        end
        newPart()
        for _, entry in ipairs(byMaterial[material]) do
            local m, f = entry[1], entry[2]
            local mesh = meshes[m]
            local corners = {}
            local newNodes, seenNodes = 0, {}
            for c = 1, 3 do
                local v = mesh.faces[(f - 1) * 3 + c]
                corners[c] = v
                for _, influence in ipairs(influences[m][v]) do
                    local node = influence[1]
                    if not part.paletteOf[node] and not seenNodes[node] then
                        seenNodes[node] = true
                        newNodes = newNodes + 1
                    end
                end
            end
            if #part.palette + newNodes > MAXIMUM_PALETTE_NODES or #part.vertices + 3 > MAXIMUM_PART_VERTICES or
                #part.triangles >= MAXIMUM_PART_VERTICES then
                newPart()
            end

            local triangle = {}
            for c = 1, 3 do
                local corner = (f - 1) * 3 + c
                local v = corners[c]
                local u, w = 0, 0
                local tv = mesh.tvFaces[corner]
                if tv and tv >= 1 and tv <= #mesh.uvs / 2 then
                    u, w = mesh.uvs[tv * 2 - 1], mesh.uvs[tv * 2]
                end
                local nx, ny, nz = mesh.normals[(corner - 1) * 3 + 1], mesh.normals[(corner - 1) * 3 + 2],
                                   mesh.normals[(corner - 1) * 3 + 3]
                local key = ("%d %d %.9g %.9g %.9g %.9g %.9g"):format(m, v, u, w, nx, ny, nz)
                local index = part.vertexOf[key]
                if not index then
                    local slots = {}
                    for s, influence in ipairs(influences[m][v]) do
                        local node = influence[1]
                        if not part.paletteOf[node] then
                            part.palette[#part.palette + 1] = node
                            part.paletteOf[node] = #part.palette - 1
                        end
                        slots[s] = {part.paletteOf[node], influence[2], node}
                    end
                    local p = (v - 1) * 3
                    index = #part.vertices
                    part.vertices[index + 1] = {
                        position = {mesh.positions[p + 1] / scale, mesh.positions[p + 2] / scale,
                                    mesh.positions[p + 3] / scale},
                        normal = normalize({nx, ny, nz}) or {0, 0, 1},
                        -- Max V goes up, the tag's goes down; the tag keeps them divided by the base map scale
                        uv = {u / uvScale[1], (1 - w) / uvScale[2]},
                        slots = slots,
                        meshVertex = meshBase[m] + v - 1
                    }
                    part.vertexOf[key] = index
                end
                triangle[c] = index
            end
            -- The tag keeps Direct3D's order, the reverse of Max's
            part.triangles[#part.triangles + 1] = {triangle[3], triangle[2], triangle[1], mesh.smoothing[f]}
        end
    end
    check(#parts, "parts", "parts in one geometry")

    local outParts = {}
    for _, part in ipairs(parts) do
        partTangents(part)
        local nodeWeight, centroid = {}, {0, 0, 0}
        local outVertices, outTriangles, outPalette = {}, {}, {}
        for _, v in ipairs(part.vertices) do
            local values = {
                ["position"] = v.position,
                ["normal"] = v.normal,
                ["binormal"] = v.binormal,
                ["tangent"] = v.tangent,
                ["texture coords"] = v.uv,
                ["mesh vertex index"] = v.meshVertex
            }
            for s = 0, 3 do
                local slot = v.slots[s + 1]
                values["node" .. s .. " index"] = slot and slot[1] or -1
                values["node" .. s .. " weight"] = slot and slot[2] or 0
                if slot then
                    nodeWeight[slot[3]] = (nodeWeight[slot[3]] or 0) + slot[2]
                end
            end
            for k = 1, 3 do
                centroid[k] = centroid[k] + v.position[k]
            end
            outVertices[#outVertices + 1] = newElement(structs.vertex, values)
        end
        for _, t in ipairs(part.triangles) do
            outTriangles[#outTriangles + 1] = newElement(structs.triangle, {
                ["vertex0 index"] = t[1],
                ["vertex1 index"] = t[2],
                ["vertex2 index"] = t[3],
                ["smoothing groups"] = t[4]
            })
        end
        for _, node in ipairs(part.palette) do
            outPalette[#outPalette + 1] = newElement(structs.palette, {["node index"] = node})
        end
        for k = 1, 3 do
            centroid[k] = centroid[k] / math.max(1, #part.vertices)
        end
        -- Centroid nodes: the two with the most weight
        local ranked = {}
        for node, weight in pairs(nodeWeight) do
            ranked[#ranked + 1] = {node, weight}
        end
        table.sort(ranked, function(a, b)
            return a[2] > b[2] or (a[2] == b[2] and a[1] < b[1])
        end)
        local first, second = ranked[1] or {0, 1}, ranked[2]
        local total = first[2] + (second and second[2] or 0)

        stats.parts = stats.parts + 1
        stats.vertices = stats.vertices + #outVertices
        stats.triangles = stats.triangles + #outTriangles
        stats.maxPalette = math.max(stats.maxPalette, #outPalette)
        outParts[#outParts + 1] = newElement(structs.part, {
            ["shader index"] = part.material,
            ["centroid primary node"] = first[1],
            ["centroid secondary node"] = second and second[1] or -1,
            ["centroid primary weight"] = first[2] / total,
            ["centroid secondary weight"] = second and second[2] / total or 0,
            ["centroid"] = centroid,
            ["node palette"] = outPalette,
            ["vertices"] = outVertices,
            ["triangles"] = outTriangles
        })
    end
    return newElement(structs.geometry, {["parts"] = outParts})
end

-- Everything a geometry holds as text: two equal ones are stored once
local function geometrySignature(geometry)
    local out = {}
    local function add(value)
        if type(value) == "table" then
            for _, v in ipairs(value) do
                out[#out + 1] = ("%.9g"):format(v)
            end
        else
            out[#out + 1] = ("%.9g"):format(value)
        end
    end
    for _, part in ipairs(geometry["parts"]) do
        out[#out + 1] = "part"
        add(part["shader index"])
        for _, entry in ipairs(part["node palette"]) do
            add(entry["node index"])
        end
        for _, v in ipairs(part["vertices"]) do
            out[#out + 1] = "v"
            for _, key in ipairs({"position", "normal", "binormal", "tangent", "texture coords", "node0 index",
                                  "node1 index", "node2 index", "node3 index", "node0 weight", "node1 weight",
                                  "node2 weight", "node3 weight", "mesh vertex index"}) do
                add(v[key])
            end
        end
        for _, t in ipairs(part["triangles"]) do
            add({t["vertex0 index"], t["vertex1 index"], t["vertex2 index"], t["smoothing groups"]})
        end
    end
    return table.concat(out, " ")
end

-------------------------------------------------------------------------------
-- Shaders
-------------------------------------------------------------------------------

-- "D:\halo\tags\" of a path inside a tags folder, nil otherwise
local function tagsRootOf(path)
    local at = path:lower():find("\\tags\\", 1, true)
    return at and path:sub(1, at + 5) or nil
end

-- fourcc of a shader group named like a file extension ("shader_model" -> "soso")
local function shaderFourcc(defs, extension)
    for fourcc, name in pairs(defs.byFourcc) do
        if name == extension:lower() and defs:inherits(name, "shdr") then
            return fourcc
        end
    end
end

-- Shader tags named name.shader* under tagsRoot, sorted
local function findShaders(tagsRoot, name)
    local pipe = io.popen(('dir /s /b /a-d "%s%s.shader*" 2>nul'):format(tagsRoot, name))
    local found = {}
    if pipe then
        for line in pipe:lines() do
            found[#found + 1] = line
        end
        pipe:close()
    end
    table.sort(found)
    return found
end

-- Tag reference of a material: its tag file, else a shader named like it (in the model's own
-- shaders folder first, as tool.exe looks), else nil and why
local function shaderRef(defs, material, tagPath)
    local file = material.tagFile:gsub("/", "\\")
    if file == "" then
        local tagsRoot = tagsRootOf(tagPath)
        if not tagsRoot then
            return nil, "has no shader tag and the rwmodel is not saved in a tags folder to look for one"
        end
        -- Material names may end with tool.exe symbols ("%", "!"...)
        local name = material.name:gsub("[%%!@#%$%^&%*%?~]+$", "")
        local found = findShaders(tagsRoot, name)
        if #found == 0 then
            return nil, ("has no shader tag and no '%s.shader*' is in %s"):format(name, tagsRoot)
        end
        local ownFolder = (tagPath:match("^(.*\\)") or ""):lower() .. "shaders\\"
        file = found[1]
        for _, candidate in ipairs(found) do
            if candidate:lower():sub(1, #ownFolder) == ownFolder then
                file = candidate
                break
            end
        end
        print(("  material '%s' -> %s"):format(material.name, file))
    end
    local root = tagsRootOf(file)
    local base, extension = file:match("^(.*)%.([^.\\]+)$")
    local fourcc = extension and shaderFourcc(defs, extension)
    if not (root and fourcc) then
        return nil, ("'%s' is not a shader tag inside a tags folder"):format(file)
    end
    return {group = fourcc, path = base:sub(#root + 1)}
end

-------------------------------------------------------------------------------
-- The tag
-------------------------------------------------------------------------------

function rwmodel.read(input, defs, tagPath)
    tagPath = tagPath:gsub("/", "\\")
    local scene = readScene(input)
    local structs = tagElements.rwmodelStructs(defs)
    local stats = {parts = 0, vertices = 0, triangles = 0, maxPalette = 0, dropped = 0}

    check(#scene.nodes, "nodes", "nodes")
    check(#scene.materials, "shaders", "materials")
    if #scene.meshes == 0 then
        error("no meshes to export", 0)
    end
    local regions, regionOf, lodCount = collectRegions(scene.meshes)
    check(#regions, "regions", "regions")

    for i = 1, 2 do
        if math.abs(scene.uvScale[i]) < 0.0001 then
            scene.uvScale[i] = 1
        end
    end
    local root = newElement(structs.root, {
        ["base map u-scale"] = scene.uvScale[1],
        ["base map v-scale"] = scene.uvScale[2]
    })

    -- LODs: the distances of the root node, as many as the meshes need
    if lodCount > 1 and #scene.lodStarts < lodCount then
        error(("the meshes go up to lod%d but the root node has %d LOD distances: set its user property " ..
                  "rwmodel_lod_starts (world units, one per LOD, e.g. \"0 2.5 6 12\")"):format(lodCount - 1,
            #scene.lodStarts), 0)
    end
    for i = 1, lodCount do
        local start = i == 1 and 0 or scene.lodStarts[i]
        if i > 1 and start <= root["lods"][i - 1]["start distance"] then
            error(("LOD distances must grow: lod%d starts at %g"):format(i - 1, start), 0)
        end
        root["lods"][i] = newElement(structs.lod, {["start distance"] = start})
    end
    root["cull distance"] = scene.cullDistance

    for _, node in ipairs(scene.nodes) do
        local t = node.translation
        local translation = {t[1] / scene.scale, t[2] / scene.scale, t[3] / scene.scale}
        root["nodes"][#root["nodes"] + 1] = newElement(structs.node, {
            ["name"] = node.name,
            ["parent node index"] = node.parent,
            ["first child node index"] = node.firstChild,
            ["next sibling node index"] = node.nextSibling,
            ["default translation"] = translation,
            ["default rotation"] = node.rotation,
            ["node distance from parent"] = math.sqrt(dot(translation, translation))
        })
    end

    -- Geometries: one per region/permutation/LOD (equal ones once); a LOD without meshes uses
    -- the one before it
    local geometryOfSignature = {}
    for _, region in ipairs(regions) do
        check(#region.permutations, "permutations", "permutations of region '" .. region.name .. "'")
        local outRegion = newElement(structs.region, {["name"] = region.name})
        for _, permutation in ipairs(region.permutations) do
            local geometryOfLod = {}
            for lod = 1, lodCount do
                local meshes = permutation.lods[lod]
                if meshes then
                    local own = {parts = 0, vertices = 0, triangles = 0, maxPalette = 0, dropped = 0}
                    local geometry = buildGeometry(meshes, #scene.nodes, scene.scale, scene.uvScale, structs, own)
                    local signature = geometrySignature(geometry)
                    if not geometryOfSignature[signature] then
                        for k, value in pairs(own) do
                            stats[k] = k == "maxPalette" and math.max(stats[k], value) or stats[k] + value
                        end
                        root["geometries"][#root["geometries"] + 1] = geometry
                        geometryOfSignature[signature] = #root["geometries"] - 1
                    end
                    geometryOfLod[lod] = geometryOfSignature[signature]
                end
            end
            local lodGeometries, current = {}, nil
            for lod = 1, lodCount do
                current = geometryOfLod[lod] or current
                lodGeometries[lod] = current
            end
            for lod = 1, lodCount do
                -- Missing LOD 0: the first one it has
                local geometry = lodGeometries[lod]
                if geometry == nil then
                    for later = lod + 1, lodCount do
                        geometry = geometry or geometryOfLod[later]
                    end
                end
                lodGeometries[lod] = newElement(structs.permutationLod, {["geometry"] = geometry})
            end
            outRegion["permutations"][#outRegion["permutations"] + 1] = newElement(structs.permutation, {
                ["name"] = permutation.name,
                -- "~" in front: tool.exe's mark for "cannot be chosen randomly"
                ["flags"] = permutation.name:sub(1, 1) == "~" and 1 or 0,
                ["lod geometries"] = lodGeometries
            })
        end
        root["regions"][#root["regions"] + 1] = outRegion
    end
    check(#root["geometries"], "geometries", "geometries")

    -- Markers: their own region and permutation, or every permutation of every region
    local markerOf, instanceCount = {}, 0
    for _, marker in ipairs(scene.markers) do
        if marker.node < 0 or marker.node >= #scene.nodes then
            error(("marker '%s' is not linked to a node"):format(marker.name), 0)
        end
        local places = {}
        local region = marker.region ~= "" and regionOf[marker.region:lower()]
        local permutation = region and region.permutationOf[marker.permutation:lower()]
        if region and permutation then
            local r, p
            for i, candidate in ipairs(regions) do
                if candidate == region then r = i end
            end
            for i, candidate in ipairs(region.permutations) do
                if candidate == permutation then p = i end
            end
            places[1] = {r - 1, p - 1}
        else
            if marker.region ~= "" then
                print(("  marker '%s': region '%s' / permutation '%s' not found, it goes to every permutation"):format(
                    marker.name, marker.region, marker.permutation))
            end
            for r, candidate in ipairs(regions) do
                for p = 1, #candidate.permutations do
                    places[#places + 1] = {r - 1, p - 1}
                end
            end
        end
        local outMarker = markerOf[marker.name:lower()]
        if not outMarker then
            outMarker = newElement(structs.marker, {["name"] = marker.name})
            root["markers"][#root["markers"] + 1] = outMarker
            markerOf[marker.name:lower()] = outMarker
        end
        local t = marker.translation
        for _, place in ipairs(places) do
            outMarker["instances"][#outMarker["instances"] + 1] = newElement(structs.instance, {
                ["region index"] = place[1],
                ["permutation index"] = place[2],
                ["node index"] = marker.node,
                ["translation"] = {t[1] / scene.scale, t[2] / scene.scale, t[3] / scene.scale},
                ["rotation"] = marker.rotation
            })
        end
        instanceCount = math.max(instanceCount, #outMarker["instances"])
    end
    check(#root["markers"], "markers", "markers")
    check(instanceCount, "instances", "instances of one marker")

    -- Shaders, in material order (each part names its material)
    local problems = {}
    for _, material in ipairs(scene.materials) do
        local ref, why = shaderRef(defs, material, tagPath)
        if not ref then
            problems[#problems + 1] = ("material '%s' %s"):format(material.name, why)
            ref = {group = "shdr", path = ""}
        end
        root["shaders"][#root["shaders"] + 1] = newElement(structs.shader, {
            ["shader"] = ref,
            ["permutation"] = material.permutation
        })
    end
    if #problems > 0 then
        error("shaders not found:\n" .. table.concat(problems, "\n"), 0)
    end

    print(("rwmodel: %d nodes, %d regions, %d markers, %d geometries, %d parts, %d vertices, %d triangles, %d LODs"):format(
        #root["nodes"], #root["regions"], #root["markers"], #root["geometries"], stats.parts, stats.vertices,
        stats.triangles, lodCount))
    print(("  most nodes in one part: %d"):format(stats.maxPalette))
    if stats.dropped > 0 then
        print(("  %d vertices had more than %d nodes: the weakest were dropped"):format(stats.dropped,
            MAXIMUM_INFLUENCES))
    end
    return "rwmodel", root
end

return rwmodel
