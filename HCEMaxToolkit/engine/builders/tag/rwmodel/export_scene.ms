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

-- Scene -> input of lua\exporters\rwmodel.lua (nodes, markers, materials, meshes).
-- Uses the JMS exporter's scene helpers (formats\jms\process_scene.ms, included first).

-- Max units per world unit, as the importers build (haloScale)
global rwModelMaxScale = 100.0

-- Numbers of a user property ("0 2.5 6"); #() when missing, undefined when not numbers
fn rwUserPropNumbers obj key =
(
	local value = getUserProp obj key
	if value == undefined then return #()
	local numbers = #()
	for word in filterString (value as string) " ,;" do
	(
		local n = word as float
		if n == undefined then return undefined
		append numbers n
	)
	numbers
)

-- Top node of obj's hierarchy
fn rwRootOf obj =
(
	while obj.parent != undefined do obj = obj.parent
	obj
)

-- First node above obj (itself excluded)
fn rwParentNode obj =
(
	local p = obj.parent
	while p != undefined and not (isNodeObject p) do p = p.parent
	p
)

-- Rotation of the normals of obj's mesh into world space: its object transform without
-- translation or scale
fn rwNormalMatrix obj =
(
	local tm = obj.objecttransform
	matrix3 (normalize tm.row1) (normalize tm.row2) (normalize tm.row3) [0,0,0]
)

-- Material of a face: the sub-material with its ID (wrapped like Max does), or the material
fn rwFaceMaterial mat matID =
(
	if classOf mat != Multimaterial then return mat
	if mat.materialList.count == 0 then return undefined
	local slot = findItem mat.materialIDList matID
	if slot == 0 then slot = (mod (matID - 1) mat.materialList.count) as integer + 1
	mat.materialList[slot]
)

-- Skin of each vertex: #(#(node index, weight), ...); #() without skin. Read before any
-- Edit_Normals is added (it breaks skinOps)
fn rwSkinWeights obj vertexCount nodeArray =
(
	local skinMod = getSkinModifier obj
	if skinMod == undefined then return #()
	if (try (skinOps.getVertexWeightCount skinMod 1) catch (undefined)) == undefined then return #()
	local nodeNames = for n in nodeArray collect n.name
	local nodeOfBone = for b = 1 to (skinOps.GetNumberBones skinMod) collect
		findItem nodeNames (skinOps.getBoneName skinMod b 0)
	local result = #()
	for v = 1 to vertexCount do
	(
		local list = #()
		for w = 1 to (skinOps.getVertexWeightCount skinMod v) do
		(
			local weight = skinOps.getVertexWeight skinMod v w
			local node = nodeOfBone[skinOps.getVertexWeightBoneID skinMod v w]
			if weight > 0 and node > 0 do append list #(node - 1, weight)
		)
		append result list
	)
	result
)

-- Normals of every face corner. Edit_Normals on top of the stack gives what the viewport shows:
-- explicit normals and smoothing groups. Returns #(path, count, matrix) when saved in one go,
-- otherwise the world normals (3 per face)
fn rwMeshNormals obj meshObj objIndex =
(
	local rotMatrix = rwNormalMatrix obj
	local editNormals = obj.modifiers[1]
	local added = classOf editNormals != Edit_Normals
	if added do
	(
		editNormals = Edit_Normals()
		addModifier obj editNormals
	)
	max modify mode
	select obj
	modPanel.setCurrentObject editNormals

	local result = undefined
	local path = (getDir #temp) + "\\hce_rwmodel_normals_" + objIndex as string + ".bin"
	local saved = try (meshNormalsSave obj path) catch
	(
		logger.warn "Normals of '{}' could not be read in one go ({}), using Edit_Normals" args:#(obj.name, getCurrentException())
		undefined
	)
	if saved != undefined and saved[2] == meshObj.numfaces then
		result = #(path, saved[1], rotMatrix)
	else
	(
		if saved != undefined do deleteFile path
		result = #()
		for f = 1 to meshObj.numfaces do for corner = 1 to 3 do
		(
			local id = editNormals.GetNormalID f corner
			local n = if id != undefined and id > 0 then editNormals.GetNormal id else undefined
			append result (if n != undefined then normalize (n * rotMatrix) else getFaceNormal meshObj f)
		)
	)
	if added do deleteModifier obj editNormals
	result
)

-- Smoothing groups as 32 bits (group 32 can come as a negative or a big number)
fn rwWriteSmoothing f sg =
(
	if sg < 0 then writeLong f sg #signed else writeLong f sg #unsigned
)

-- One mesh: name, region (its first named selection set), parent node, vertices, skin, UVs and
-- per face its vertices, UV vertices, material, smoothing and corner normals
fn rwWriteMesh f obj regionSet parentIndex skinWeights materials objIndex normalsFiles =
(
	local meshObj = snapshotAsMesh obj
	local normals = rwMeshNormals obj meshObj objIndex
	local saved = normals.count == 3 and classOf normals[1] == String
	if saved do append normalsFiles normals[1]

	luaWriteString f obj.name
	luaWriteString f regionSet
	luaWriteInt f parentIndex
	luaWriteInt f meshObj.numverts
	for v = 1 to meshObj.numverts do
	(
		local p = getVert meshObj v
		writeFloat f p.x
		writeFloat f p.y
		writeFloat f p.z
	)
	luaWriteInt f (if skinWeights.count > 0 then 1 else 0)
	if skinWeights.count > 0 do for v = 1 to meshObj.numverts do
	(
		local list = if v <= skinWeights.count then skinWeights[v] else #()
		luaWriteInt f list.count
		for entry in list do
		(
			luaWriteInt f entry[1]
			writeFloat f entry[2]
		)
	)
	local uvCount = meshObj.numtverts
	luaWriteInt f uvCount
	for t = 1 to uvCount do
	(
		local uv = getTVert meshObj t
		writeFloat f uv.x
		writeFloat f uv.y
	)
	luaWriteInt f meshObj.numfaces
	if saved then
	(
		luaWriteInt f 1
		luaWriteString f normals[1]
		luaWriteInt f normals[2]
		for r = 1 to 4 do
		(
			local row = normals[3][r]
			writeFloat f row.x
			writeFloat f row.y
			writeFloat f row.z
		)
	)
	else
		luaWriteInt f 0

	for i = 1 to meshObj.numfaces do
	(
		local face = getFace meshObj i
		luaWriteInt f face.x
		luaWriteInt f face.y
		luaWriteInt f face.z
		if uvCount > 0 do
		(
			local tvFace = getTVFace meshObj i
			luaWriteInt f tvFace.x
			luaWriteInt f tvFace.y
			luaWriteInt f tvFace.z
		)
		local mat = rwFaceMaterial obj.material (getFaceMatID meshObj i)
		luaWriteInt f (if mat == undefined then -1 else (findItem materials mat) - 1)
		rwWriteSmoothing f (getFaceSmoothGroup meshObj i)
		if not saved do for c = 1 to 3 do
		(
			local n = normals[(i - 1) * 3 + c]
			writeFloat f n.x
			writeFloat f n.y
			writeFloat f n.z
		)
	)
	delete meshObj
)

-- The input file while it is being written (closed if the scene reading fails)
struct RWOpenedInput (file)

-- Writes the scene as the rwmodel exporter's input; opened.file keeps it to close it.
-- Returns the normals files to delete, or a string saying what is wrong
fn rwWriteSceneInput opened =
(
	local nodeArray = collectSceneNodes()
	if nodeArray.count == 0 then return "No root node: one visible node without parent is needed ('b ', 'b_', 'bone', 'frame' or 'bip01')."
	local rootNode = nodeArray[1]

	local lodStarts = rwUserPropNumbers rootNode "rwmodel_lod_starts"
	if lodStarts == undefined then return "The root node's rwmodel_lod_starts are not numbers (e.g. \"0 2.5 6\")."
	local cull = rwUserPropNumbers rootNode "rwmodel_cull_distance"
	if cull == undefined then return "The root node's rwmodel_cull_distance is not a number."
	local uvScale = rwUserPropNumbers rootNode "rwmodel_uv_scale"
	if uvScale == undefined or uvScale.count != 2 then uvScale = #(1, 1)

	-- Meshes: like the JMS, visible geometry under the root with a node above it
	local meshes = #()
	local parents = #()
	for obj in objects where not obj.isHidden and (isGeometryObject obj) and obj.parent != undefined and \
		not (isNodeObject obj) and not (isMarkerObject obj) and (rwRootOf obj) == rootNode do
	(
		local parentIndex = getNodeIndex (rwParentNode obj) nodeArray
		if parentIndex >= 0 do
		(
			append meshes obj
			append parents parentIndex
		)
	)
	if meshes.count == 0 then return "No meshes under the root node."

	-- Region of each mesh: its first named selection set
	local regionSets = for m in meshes collect ""
	for s = 1 to selectionSets.count do
	(
		local selSet = selectionSets[s]
		for item in selSet do
		(
			local i = findItem meshes item
			if i > 0 and regionSets[i] == "" do regionSets[i] = selSet.name
		)
	)

	-- Materials the faces use, in order of appearance
	local materials = #()
	local noMaterial = #()
	for obj in meshes do
	(
		if obj.material == undefined then (append noMaterial obj.name; continue)
		local meshObj = snapshotAsMesh obj
		local ids = #{}
		for i = 1 to meshObj.numfaces do ids[getFaceMatID meshObj i] = true
		delete meshObj
		for id in ids do
		(
			local mat = rwFaceMaterial obj.material id
			if mat == undefined then appendIfUnique noMaterial obj.name
			else appendIfUnique materials mat
		)
	)
	if noMaterial.count > 0 then
	(
		local text = "These meshes have faces without a material:\n"
		for n in noMaterial do text += "\n  " + n
		return text
	)

	-- Skin first: Edit_Normals (added for the normals) breaks skinOps
	local skins = #()
	for obj in meshes do
	(
		local meshObj = snapshotAsMesh obj
		append skins (rwSkinWeights obj meshObj.numverts nodeArray)
		delete meshObj
	)

	local childIndices = buildChildIndicesArrays nodeArray
	local f = luaOpenTagInput "rwmodel" 1
	opened.file = f
	luaWriteFloat f rwModelMaxScale
	luaWriteInt f lodStarts.count
	for d in lodStarts do luaWriteFloat f d
	luaWriteFloat f (if cull.count > 0 then cull[1] else 0)
	luaWriteFloat f uvScale[1]
	luaWriteFloat f uvScale[2]

	luaWriteInt f nodeArray.count
	for i = 1 to nodeArray.count do
	(
		local obj = nodeArray[i]
		luaWriteString f obj.name
		luaWriteInt f (getNodeIndex obj.parent nodeArray)
		luaWriteInt f (getFirstChildIndex i childIndices)
		luaWriteInt f (getNextSiblingIndex i childIndices)
		for v in (getNodeTranslation obj) do luaWriteFloat f v
		for v in (getNodeRotationQuat obj) do luaWriteFloat f v
	)

	-- Markers: place relative to their node; region/permutation from the import ("" = all)
	local markerObjs = for obj in objects where not obj.isHidden and (isMarkerObject obj) and obj.parent != undefined and \
		(rwRootOf obj) == rootNode and (getNodeIndex (rwParentNode obj) nodeArray) >= 0 collect obj
	luaWriteInt f markerObjs.count
	for obj in markerObjs do
	(
		local node = rwParentNode obj
		local tm = obj.transform * inverse node.transform
		local q = normalize tm.rotationpart
		luaWriteString f (substring obj.name 2 -1)
		luaWriteInt f (getNodeIndex node nodeArray)
		luaWriteFloat f tm.translationpart.x
		luaWriteFloat f tm.translationpart.y
		luaWriteFloat f tm.translationpart.z
		for v in #(q.x, q.y, q.z, q.w) do luaWriteFloat f v
		local region = getUserProp obj "rwmodel_region"
		local permutation = getUserProp obj "rwmodel_permutation"
		luaWriteString f (if region == undefined then "" else region as string)
		luaWriteString f (if permutation == undefined then "" else permutation as string)
	)

	luaWriteInt f materials.count
	for mat in materials do
	(
		local hasFields = hasShaderTagFields mat
		luaWriteString f mat.name
		luaWriteString f (if hasFields then mat.tagFile else "")
		luaWriteInt f (if hasFields then mat.modelPermutation else 0)
	)

	local normalsFiles = #()
	luaWriteInt f meshes.count
	for i = 1 to meshes.count do
		rwWriteMesh f meshes[i] regionSets[i] parents[i] skins[i] materials i normalsFiles
	fclose f
	opened.file = undefined
	normalsFiles
)

-- Exports the scene as an rwmodel tag. Returns "" when it worked, otherwise what went wrong
fn exportRWModelScene tagPath =
(
	local selected = selection as array
	local opened = RWOpenedInput()
	local written = undefined
	try (written = rwWriteSceneInput opened)
	catch (written = "Error reading the scene: " + getCurrentException())
	if opened.file != undefined do fclose opened.file
	if selected.count > 0 then select selected else clearSelection()
	if classOf written == String then return written

	-- Like luaWriteTag, but keeps Lua's message for the user
	local inPath = luaTagInputPath "rwmodel"
	local result = runLuaJit ("\"" + rootEngine + "lua\\run.lua\" bridge.tag write rwmodel \"" + inPath + "\" \"" + tagPath + "\"")
	deleteFile inPath
	for path in written do deleteFile path
	if result[2] != "" do logger.info "Lua: {}" args:#(result[2])
	if result[1] != 0 then
	(
		logger.error "rwmodel export failed: {}" args:#(result[3])
		return trimRight result[3]
	)
	""
)

scriptName = getFilenameFile (getThisScriptFilename()) + getFilenameType (getThisScriptFilename())
logger.info "{} loaded." args:#(scriptName)
