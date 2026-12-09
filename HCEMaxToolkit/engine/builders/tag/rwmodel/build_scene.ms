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

-- Builds an rwmodel (RWModelDef, lua_reader.ms) in the scene. Nodes, markers and materials
-- use the gbxmodel builder (builders\tag\gbxmodel\build_scene.ms, included first).

-- Skin of up to 4 nodes per vertex; createdNodes are in tag order (skin bone n = node n)
fn rwApplySkin meshObj geoMesh createdNodes =
(
	local skinMod = Skin()
	addModifier meshObj skinMod
	skinMod.bone_Limit = 4
	-- The skin only updates after the last bone
	for n = 1 to createdNodes.count do
		skinOps.addBone skinMod createdNodes[n] (if n == createdNodes.count then 1 else 0)

	for v = 1 to geoMesh.nodeIndices.count do
	(
		local bones = #()
		local weights = #()
		for s = 1 to 4 do
		(
			local nodeIndex = geoMesh.nodeIndices[v][s]
			local weight = geoMesh.nodeWeights[v][s]
			if nodeIndex > 0 and nodeIndex <= createdNodes.count and weight > 0 do
			(
				append bones nodeIndex
				append weights weight
			)
		)
		if bones.count > 0 do skinOps.ReplaceVertexWeights skinMod v bones weights
	)
)

-- One mesh per permutation LOD, named "<region> <permutation> lod<n>". A LOD that draws the same
-- geometry as the LOD before it gets none (the export fills it in the same way)
fn createRWModelGeometry model createdNodes =
(
	local geometryLayer = LayerManager.getLayerFromName "Geometry Model"
	if geometryLayer == undefined then
		geometryLayer = LayerManager.newLayerFromName "Geometry Model"

	local createdMeshes = #()
	for region in model.regions do
	(
		local regionMeshes = #()
		for permutation in region.permutations do
		(
			for lodIndex = 1 to permutation.lodGeometries.count do
			(
				local geometryIndex = permutation.lodGeometries[lodIndex] + 1
				if geometryIndex < 1 or geometryIndex > model.geometries.count then continue
				if lodIndex > 1 and permutation.lodGeometries[lodIndex - 1] + 1 == geometryIndex then continue

				local geoMesh = model.geometries[geometryIndex]
				if geoMesh.faces.count == 0 then continue

				local meshObj = mesh vertices:geoMesh.positions faces:geoMesh.faces materialIDs:geoMesh.matIDs
				meshObj.name = region.name + " " + permutation.name + " lod" + ((lodIndex - 1) as string)
				meshObj.wirecolor = color 0 0 0  -- black, like the gbxmodel

				-- UVs per corner, so seams keep their own UV on the same vertex
				setNumTVerts meshObj geoMesh.uvs.count
				buildTVFaces meshObj
				for i = 1 to geoMesh.uvs.count do setTVert meshObj i geoMesh.uvs[i]
				for i = 1 to geoMesh.tvFaces.count do setTVFace meshObj i geoMesh.tvFaces[i]

				for i = 1 to geoMesh.smoothing.count do setFaceSmoothGroup meshObj i geoMesh.smoothing[i]

				-- Explicit normals per corner: the shading is the exported one
				try (meshNormalsSetPerCorner meshObj geoMesh.tvFaces geoMesh.normals)
				catch (logger.warn "Explicit normals not applied to '{}': {}" args:#(meshObj.name, getCurrentException()))

				if createdNodes.count > 0 do rwApplySkin meshObj geoMesh createdNodes

				geometryLayer.addNode meshObj
				if createdNodes[1] != undefined do meshObj.parent = createdNodes[1]
				append createdMeshes meshObj
				append regionMeshes meshObj
			)
		)

		-- Named Selection Set per region, added to an existing one
		if regionMeshes.count > 0 do
		(
			local existingSet = selectionSets[region.name]
			if existingSet != undefined do
				for obj in existingSet where findItem regionMeshes obj == 0 do append regionMeshes obj
			selectionSets[region.name] = regionMeshes
		)
	)
	createdMeshes
)

-- LOD start distances, cull distance (world units) and base map UV scale kept on the root node
-- for the export (export_scene.ms)
fn rwStoreLods model createdNodes =
(
	if createdNodes.count == 0 or createdNodes[1] == undefined then return false
	local starts = ""
	for i = 1 to model.lodStarts.count do
		starts += (if i > 1 then " " else "") + (formattedPrint model.lodStarts[i] format:".4f")
	setUserProp createdNodes[1] "rwmodel_lod_starts" starts
	setUserProp createdNodes[1] "rwmodel_cull_distance" (formattedPrint model.cullDistance format:".4f")
	setUserProp createdNodes[1] "rwmodel_uv_scale" ((model.uScale as string) + " " + (model.vScale as string))
	true
)

-- Region and permutation of each marker, so the export puts it back there. createdMarkers are in
-- the order of createGBXModelMarkers; a reused marker shown in several places stays for all of them
fn rwTagMarkers model createdMarkers =
(
	local places = #()
	for region in model.regions do
		for permutation in region.permutations do
			for marker in permutation.localMarkers do append places #(region.name, permutation.name)
	if places.count != createdMarkers.count then return false
	for i = 1 to createdMarkers.count do
	(
		local obj = createdMarkers[i]
		local uses = 0
		for other in createdMarkers where other == obj do uses += 1
		setUserProp obj "rwmodel_region" (if uses == 1 then places[i][1] else "")
		setUserProp obj "rwmodel_permutation" (if uses == 1 then places[i][2] else "")
	)
	true
)

-- model: RWModelDef from readRwModelWithLua. Uses the gbxmodel import settings.
fn buildRWModelMesh model modelName modelPath =
(
	local section = "import_gbxmodel"
	local importNodes = configManager.getBool section "import_nodes" true
	local importMarkers = configManager.getBool section "import_markers" true
	local importGeometry = configManager.getBool section "import_geometry" true
	local reuseNodes = configManager.getBool section "reuse_existing_nodes" true
	local reuseMarkers = configManager.getBool section "reuse_existing_markers" true
	local nodePrefix = trimLeft (trimRight (configManager.getString section "node_prefix" ""))

	-- Renamed before the skeleton search, so reuse matches the prefixed names
	for n in model.nodes do n.name = applyNodePrefix n.name nodePrefix

	local t1 = timestamp()
	local createdNodes = createGBXModelNodes model.nodes createNodes:importNodes reuseNodes:reuseNodes
	logger.info "Nodes created: {} in {} ms" args:#(createdNodes.count, (timestamp() - t1))
	if rwStoreLods model createdNodes do
		logger.info "LODs: {} (cull distance {})" args:#(model.lodStarts as string, model.cullDistance)

	local t2 = timestamp()
	local createdMarkers = if importMarkers then createGBXModelMarkers model.regions createdNodes reuseMarkers:reuseMarkers else #()
	rwTagMarkers model createdMarkers
	logger.info "Markers created: {} in {} ms" args:#(createdMarkers.count, (timestamp() - t2))

	local t3 = timestamp()
	local createdMeshes = if importGeometry then createRWModelGeometry model createdNodes else #()
	logger.info "Geometry built: {} in {} ms" args:#(createdMeshes.count, (timestamp() - t3))
	if createdMeshes.count == 0 then return createdMeshes

	local t4 = timestamp()
	local multiMat = createGBXModelMultiMaterial modelPath model.shaders modelName
	if multiMat != undefined do
	(
		meditMaterials[1] = multiMat
		for m in createdMeshes do m.material = multiMat
		updateGlyphFxOpacity createdMeshes
	)
	logger.info "Materials created in {} ms" args:#(timestamp() - t4)
	createdMeshes
)

scriptName = getFilenameFile (getThisScriptFilename()) + getFilenameType (getThisScriptFilename())
logger.info "{} loaded." args:#(scriptName)
