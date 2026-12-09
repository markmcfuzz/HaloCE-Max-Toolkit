-- New tag elements for writers: every field at its empty value, then the given values.
local tagDefs = require "tags.tag_defs"

local readAs = tagDefs.readAs

local tagElements = {}

-- Compiled struct of the block field key of struct structDef
function tagElements.blockOf(defs, structDef, key)
    for _, field in ipairs(structDef.fields) do
        if field.key == key then
            return defs:blockStruct(field)
        end
    end
    error(("%s has no block '%s'"):format(structDef.name, key), 0)
end

-- New element of structDef with values on top (a key that is not a field is an error)
function tagElements.new(structDef, values)
    local element = {}
    for _, field in ipairs(structDef.fields) do
        local r = field.readAs
        if r == readAs.float2 then
            element[field.key] = {0, 0}
        elseif r == readAs.float3 then
            element[field.key] = {0, 0, 0}
        elseif r == readAs.float4 then
            element[field.key] = {0, 0, 0, 1}
        elseif r == readAs.string then
            element[field.key] = ""
        elseif r == readAs.tagRef then
            element[field.key] = {group = "\255\255\255\255", path = ""}
        elseif r == readAs.block then
            element[field.key] = {}
        else
            element[field.key] = 0
        end
    end
    for key, value in pairs(values or {}) do
        if element[key] == nil then
            error(("%s has no field '%s'"):format(structDef.name, key), 0)
        end
        element[key] = value
    end
    return element
end

-- Compiled structs of the rwmodel, by short name (root, node, part, vertex...)
function tagElements.rwmodelStructs(defs)
    local blockOf = tagElements.blockOf
    local root = defs:rootStruct(defs:group("rwmodel"))
    local region = blockOf(defs, root, "regions")
    local permutation = blockOf(defs, region, "permutations")
    local marker = blockOf(defs, root, "markers")
    local geometry = blockOf(defs, root, "geometries")
    local part = blockOf(defs, geometry, "parts")
    return {
        root = root,
        lod = blockOf(defs, root, "lods"),
        node = blockOf(defs, root, "nodes"),
        shader = blockOf(defs, root, "shaders"),
        region = region,
        permutation = permutation,
        permutationLod = blockOf(defs, permutation, "lod geometries"),
        marker = marker,
        instance = blockOf(defs, marker, "instances"),
        geometry = geometry,
        part = part,
        palette = blockOf(defs, part, "node palette"),
        vertex = blockOf(defs, part, "vertices"),
        triangle = blockOf(defs, part, "triangles")
    }
end

return tagElements
