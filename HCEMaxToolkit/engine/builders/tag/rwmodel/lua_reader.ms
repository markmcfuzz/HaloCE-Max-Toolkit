------------------------------------------------------------------------------
--	Copyright (C) 2026 - Present Mark McFuzz (mailto:mark.mcfuzz@gmail.com)
--	This program is free software; you can redistribute it and/or modify it
--	under the terms of the GNU General Public License as published by the
--	Free Software Foundation; either version 2 of the License, or (at your
--	option) any later version. This program is distributed in the hope that
--	it will be useful, but WITHOUT ANY WARRANTY; without even the implied
--	warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See
--	the GNU General Public License for more details. A full copy of this
--	license is available at http://www.gnu.org/licenses/gpl.txt.
------------------------------------------------------------------------------

-- Reads an rwmodel into an RWModelDef. The read order must match rwmodel.write() in
-- lua\importers\rwmodel.lua. Nodes, regions and markers reuse the gbxmodel structs.

-- lodGeometries: 0-based geometry per LOD (-1 = none); localMarkers: GBXLocalMarker
struct RWPermutationDef (name, flags, lodGeometries, localMarkers)

-- One geometry with its parts merged. Per Max vertex: positions, nodeIndices/nodeWeights
-- (4 each, 1-based, 0 = none). Per corner (tag vertex): uvs, normals. Per face: faces
-- (Max vertices), tvFaces (corners), matIDs, smoothing.
struct RWGeometryMeshDef (positions, nodeIndices, nodeWeights, uvs, normals, faces, tvFaces, matIDs, smoothing)

-- lodStarts: world units per LOD; cullDistance: 0 = never culled
struct RWModelDef (lodStarts, cullDistance, nodes, regions, geometries, shaders, uScale, vScale)

fn rwReadRegions f =
(
	for r = 1 to (luaReadInt f) collect
	(
		local regionName = readString f
		local permutations = for p = 1 to (luaReadInt f) collect
		(
			local permName = readString f
			local flags = luaReadInt f
			local lodGeometries = for i = 1 to (luaReadInt f) collect luaReadInt f
			local markers = gbxReadMarkers f
			RWPermutationDef name:permName flags:flags lodGeometries:lodGeometries localMarkers:markers
		)
		GBXRegion name:regionName permutations:permutations
	)
)

fn rwReadGeometry f =
(
	local vertexCount = luaReadInt f
	local cornerCount = luaReadInt f
	local faceCount = luaReadInt f
	local geoMesh = RWGeometryMeshDef()
	geoMesh.positions = for v = 1 to vertexCount collect luaReadPoint3 f
	geoMesh.nodeIndices = for v = 1 to vertexCount collect
	(
		local a = luaReadInt f
		local b = luaReadInt f
		local c = luaReadInt f
		local d = luaReadInt f
		#(a, b, c, d)
	)
	geoMesh.nodeWeights = for v = 1 to vertexCount collect
	(
		local a = readFloat f
		local b = readFloat f
		local c = readFloat f
		local d = readFloat f
		#(a, b, c, d)
	)
	geoMesh.uvs = for i = 1 to cornerCount collect
	(
		local u = readFloat f
		local v = readFloat f
		[u, v, 0]
	)
	geoMesh.normals = for i = 1 to cornerCount collect luaReadPoint3 f
	geoMesh.faces = for i = 1 to faceCount collect
	(
		local a = luaReadInt f
		local b = luaReadInt f
		local c = luaReadInt f
		[a, b, c]
	)
	geoMesh.tvFaces = for i = 1 to faceCount collect
	(
		local a = luaReadInt f
		local b = luaReadInt f
		local c = luaReadInt f
		[a, b, c]
	)
	geoMesh.matIDs = for i = 1 to faceCount collect luaReadInt f
	geoMesh.smoothing = for i = 1 to faceCount collect luaReadInt f
	geoMesh
)

-- Returns an RWModelDef, or undefined on error (details in the log)
fn readRwModelWithLua tagPath =
(
	local f = luaExportTag "rwmodel" 1 tagPath options:#(haloScale)
	if f == undefined then return undefined

	local uScale = readFloat f
	local vScale = readFloat f
	local lodStarts = for i = 1 to (luaReadInt f) collect readFloat f
	local cullDistance = readFloat f
	local nodes = gbxReadNodes f
	local regions = rwReadRegions f
	local shaders = gbxReadShaders f
	local geometries = for g = 1 to (luaReadInt f) collect rwReadGeometry f
	luaCloseExport f "rwmodel"

	RWModelDef lodStarts:lodStarts cullDistance:cullDistance nodes:nodes regions:regions \
		geometries:geometries shaders:shaders uScale:uScale vScale:vScale
)

scriptName = getFilenameFile (getThisScriptFilename()) + getFilenameType (getThisScriptFilename())
logger.info "{} loaded." args:#(scriptName)
