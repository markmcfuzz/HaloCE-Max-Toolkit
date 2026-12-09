-- rwmodel -> 3ds Max: LODs, nodes, regions/markers, shaders and one mesh per geometry.
-- Read in Max by builders\tag\rwmodel\lua_reader.ms; options: { halo scale }.
local rwmodel = {group = "rwmodel", version = 1}

-- Appends every value after list to the end of list
local function push(list, ...)
    local count = #list
    for i = 1, select("#", ...) do
        list[count + i] = select(i, ...)
    end
end

-- All parts of a geometry as one mesh. Vertices with the same mesh vertex index are one Max
-- vertex; every tag vertex is a corner with its own UV and normal.
local function buildGeometry(geometry, nodeCount, scale, uScale, vScale)
    local mesh = {
        positions = {}, -- per Max vertex
        nodes = {}, -- 4 per Max vertex, 1-based global, 0 = none
        weights = {},
        uvs = {}, -- per corner
        normals = {},
        faces = {}, -- Max vertices, 1-based
        tvFaces = {}, -- corners, 1-based
        matIds = {},
        smoothing = {},
        vertexCount = 0,
        cornerCount = 0
    }
    local maxVertexOf = {} -- mesh vertex index -> Max vertex
    for _, part in ipairs(geometry["parts"]) do
        local palette = part["node palette"]
        local cornerOffset = mesh.cornerCount
        local vertexOf = {} -- part vertex (0-based) -> Max vertex
        for i, v in ipairs(part["vertices"]) do
            local key = v["mesh vertex index"]
            local maxVertex = maxVertexOf[key]
            if not maxVertex then
                mesh.vertexCount = mesh.vertexCount + 1
                maxVertex = mesh.vertexCount
                maxVertexOf[key] = maxVertex
                local p = v["position"]
                push(mesh.positions, p[1] * scale, p[2] * scale, p[3] * scale)
                for slot = 0, 3 do
                    local index = v["node" .. slot .. " index"]
                    local entry = index >= 0 and palette[index + 1]
                    local node = entry and entry["node index"] or -1
                    if node >= 0 and node < nodeCount then
                        push(mesh.nodes, node + 1)
                        push(mesh.weights, v["node" .. slot .. " weight"])
                    else
                        push(mesh.nodes, 0)
                        push(mesh.weights, 0)
                    end
                end
            end
            vertexOf[i - 1] = maxVertex
            -- Scale first, then flip V (flipping first shifts V when the scale is not whole)
            local uv = v["texture coords"]
            push(mesh.uvs, uv[1] * uScale, 1 - uv[2] * vScale)
            local n = v["normal"]
            push(mesh.normals, n[1], n[2], n[3])
            mesh.cornerCount = mesh.cornerCount + 1
        end

        local vertexCount = #part["vertices"]
        local matId = part["shader index"] + 1
        for _, t in ipairs(part["triangles"]) do
            local a = t["vertex0 index"] % 65536
            local b = t["vertex1 index"] % 65536
            local c = t["vertex2 index"] % 65536
            if a < vertexCount and b < vertexCount and c < vertexCount then
                -- The tag keeps Direct3D's order; Max faces go the other way
                push(mesh.faces, vertexOf[c], vertexOf[b], vertexOf[a])
                push(mesh.tvFaces, cornerOffset + c + 1, cornerOffset + b + 1, cornerOffset + a + 1)
                push(mesh.matIds, matId)
                push(mesh.smoothing, t["smoothing groups"])
            end
        end
    end
    return mesh
end

-- Model markers grouped by region and permutation: markers[region][permutation] = list
local function permutationMarkers(root)
    local result = {}
    for _, marker in ipairs(root["markers"]) do
        for _, instance in ipairs(marker["instances"]) do
            local r, p = instance["region index"] + 1, instance["permutation index"] + 1
            result[r] = result[r] or {}
            result[r][p] = result[r][p] or {}
            push(result[r][p], {
                name = marker["name"],
                node = instance["node index"],
                rotation = instance["rotation"],
                translation = instance["translation"]
            })
        end
    end
    return result
end

-------------------------------------------------------------------------------
-- Output (same order as readRwModelWithLua)
-------------------------------------------------------------------------------

function rwmodel.write(root, output, options)
    local scale = assert(tonumber(options[1]), "missing halo scale option")
    local uScale = root["base map u-scale"]
    local vScale = root["base map v-scale"]
    if math.abs(uScale) < 0.0001 then
        uScale = 1
    end
    if math.abs(vScale) < 0.0001 then
        vScale = 1
    end
    output:floats({uScale, vScale})

    output:int(#root["lods"])
    for _, lod in ipairs(root["lods"]) do
        output:float(lod["start distance"])
    end
    output:float(root["cull distance"])

    output:int(#root["nodes"])
    for _, node in ipairs(root["nodes"]) do
        output:string(node["name"])
        output:ints({
            node["next sibling node index"],
            node["first child node index"],
            node["parent node index"]
        })
        output:floats(node["default translation"])
        output:floats(node["default rotation"])
        output:float(node["node distance from parent"])
    end

    local markers = permutationMarkers(root)
    output:int(#root["regions"])
    for r, region in ipairs(root["regions"]) do
        output:string(region["name"])
        output:int(#region["permutations"])
        for p, permutation in ipairs(region["permutations"]) do
            output:string(permutation["name"])
            output:int(permutation["flags"])
            local lods = permutation["lod geometries"]
            output:int(#lods)
            for _, lod in ipairs(lods) do
                output:int(lod["geometry"])
            end
            local list = markers[r] and markers[r][p] or {}
            output:int(#list)
            for _, marker in ipairs(list) do
                output:string(marker.name)
                output:int(marker.node)
                output:floats(marker.rotation)
                output:floats(marker.translation)
            end
        end
    end

    output:int(#root["shaders"])
    for _, shader in ipairs(root["shaders"]) do
        output:tagref(shader["shader"])
        output:int(shader["permutation"])
    end

    output:int(#root["geometries"])
    for _, geometry in ipairs(root["geometries"]) do
        local mesh = buildGeometry(geometry, #root["nodes"], scale, uScale, vScale)
        output:ints({mesh.vertexCount, mesh.cornerCount, #mesh.matIds})
        output:floats(mesh.positions)
        output:ints(mesh.nodes)
        output:floats(mesh.weights)
        output:floats(mesh.uvs)
        output:floats(mesh.normals)
        output:ints(mesh.faces)
        output:ints(mesh.tvFaces)
        output:ints(mesh.matIds)
        output:ints(mesh.smoothing)
    end
end

return rwmodel
