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

-- Opens the Qt tag editor (engine\core\tag_editor) when an object tag Point is selected and gives
-- it the Point's fields. The tagEditor* functions are called from Python.

-- True for a Point made by import_object.ms or import_physics.ms (it has the tag fields)
fn isObjectTagContainer obj = isValidNode obj and (try (obj.fieldKeys != undefined) catch (false))

-- Mass point spheres of a physics tag Point (before the functions that use them)
fileIn (rootEngine + "builders\\tag\\physics\\mass_points.ms")

-- The physics tag Point a mass point sphere belongs to, or undefined
fn massPointOwner obj =
(
	local owner = undefined
	for p in helpers while owner == undefined do
		if isPhysicsTagContainer p and findItem (for n in p.physicsNodes collect n) obj > 0 do owner = p
	owner
)

-- The selected tag Point (or the physics Point of a selected mass point sphere), or undefined
fn tagEditorSelected =
(
	if selection.count != 1 then return undefined
	local obj = selection[1]
	if isObjectTagContainer obj then obj else massPointOwner obj
)

-- 0-based mass point of the selected sphere, -1 when no sphere is selected
fn tagEditorSelectedMassPoint =
(
	if selection.count != 1 or isObjectTagContainer selection[1] then return -1
	local owner = massPointOwner selection[1]
	if owner == undefined then -1 else (findItem (for n in owner.physicsNodes collect n) selection[1]) - 1
)

-- Names of a physics Point's model nodes in tag order ("" for a deleted one)
fn tagEditorModelNodeNames obj =
(
	local names = #()
	if isPhysicsTagContainer obj do
		for n in obj.modelNodes do append names (if isValidNode n then n.name else "")
	names
)

-- Handle of the one selected node (any kind), 0 otherwise
fn tagEditorSelectedHandle = if selection.count == 1 then selection[1].inode.handle else 0

-- Stores one field (undoable). Returns false when the key is not there
fn tagEditorSetField obj key text =
(
	local i = findItem (for k in obj.fieldKeys collect k) key
	if i == 0 then return false
	undo "Edit Tag Field" on
	(
		obj.fieldValues[i] = text
		-- Same undo step: the mass point's sphere follows its fields
		if isPhysicsTagContainer obj do applyPhysicsField obj key
	)
	true
)

-- Sets several fields as one undo step (a mass point's role); on physics, its sphere follows
fn tagEditorSetFieldList obj keys values =
(
	local allKeys = for k in obj.fieldKeys collect k
	local keyList = for k in keys collect (k as string)
	local valueList = for v in values collect (v as string)
	undo "Edit Tag Fields" on
	(
		for n = 1 to keyList.count do
		(
			local i = findItem allKeys keyList[n]
			if i > 0 do obj.fieldValues[i] = valueList[n]
		)
		if isPhysicsTagContainer obj and keyList.count > 0 do applyPhysicsField obj keyList[1]
	)
	true
)

-- Replaces every field (block elements added, duplicated or deleted), as one undo step
fn tagEditorSetFields obj keys values =
(
	undo "Edit Tag Block" on
	(
		local oldKeys = for k in obj.fieldKeys collect k
		local oldValues = for v in obj.fieldValues collect v
		obj.fieldKeys = for k in keys collect (k as string)
		obj.fieldValues = for v in values collect (v as string)
		-- Mass points added or deleted: so are their spheres
		if isPhysicsTagContainer obj do reconcilePhysicsMassPoints obj oldKeys oldValues
	)
	true
)

-- The Influence helper of the bounding radius (bounding_radius.ms), a child of the Point
fn boundingRadiusHelpers obj =
	for c in obj.children where classOf c == InfluenceHelper and matchPattern c.name pattern:"*.boundingRadius" collect c

fn objectPhysicsPoints obj = for c in obj.children where isPhysicsTagContainer c collect c

-- A vehicle's physics: the physics Points linked under it, each with its spheres
fn objectPhysicsParts obj =
(
	local parts = #()
	for p in objectPhysicsPoints obj do
	(
		append parts p
		for n in p.physicsNodes where isValidNode n do append parts n
	)
	parts
)

-- Everything the Point contains: its lists plus its child dummies
fn tagContentNodes obj =
(
	local nodes = for n in obj.memberNodes where isValidNode n collect n
	join nodes (objectPhysicsParts obj)
	join nodes (boundingRadiusHelpers obj)
	-- An actor variant's unit and weapon: their Points and what they contain
	for c in obj.children where isObjectTagContainer c and not (isPhysicsTagContainer c) do
	(
		append nodes c
		join nodes (tagContentNodes c)
	)
	nodes
)

fn tagEditorSelectContents obj =
(
	if isObjectTagContainer obj do select (tagContentNodes obj)
)

-- Layers where the importers put what each reference brings ("animation": nothing imported yet)
fn tagRefLayers part = case part of
(
	"model": #("Geometry Model", "Nodes", "Markers")
	"collision": #("Collision Model", "Pathfinding Spheres")
	"physics": #("Physics")
	default: #()
)

-- False for Points saved before the reference lists (object_tag_ca.ms)
fn hasTagParts obj = try (obj.partsVersion != undefined) catch (false)

-- Nodes of a reference ("model", "collision", "physics"; "boundingRadius" = its helper)
fn tagRefNodes obj part =
(
	if part == "boundingRadius" then return boundingRadiusHelpers obj
	if not (hasTagParts obj) then return #()
	local list = case part of
	(
		"model": obj.modelNodes
		"collision": obj.collisionNodes
		"physics": objectPhysicsParts obj
		default: #()
	)
	for n in list where isValidNode n collect n
)

-- modelLowerLods, hideModelLods (before the functions that use them)
fileIn (rootEngine + "builders\\tag\\object\\model_lods.ms")

-- What a node of a reference is, for the eye's right-click menu (by its layer; linked
-- objects in other layers count as "Geometry"). Lower LODs are told apart in tagRefKindNodes
fn tagRefNodeKind part n =
(
	local layerName = baseLayerName n.layer.name
	case part of
	(
		"model": if layerName == "Nodes" or layerName == "Markers" then layerName else "Geometry"
		"collision": if layerName == "Pathfinding Spheres" then layerName else "Geometry"
		default: "Geometry"
	)
)

-- Nodes of a reference of those kinds (undefined = all)
fn tagRefKindNodes obj part kinds =
(
	local nodes = tagRefNodes obj part
	if kinds == undefined then return nodes
	-- Lower LODs are only looked for when Geometry or LODs are asked for
	local lodKinds = findItem kinds "Geometry" > 0 or findItem kinds "LODs" > 0
	local lowerLods = if part == "model" and lodKinds then modelLowerLods nodes else #()
	for n in nodes where findItem kinds (if findItem lowerLods n > 0 then "LODs" else tagRefNodeKind part n) > 0 collect n
)

fn setTagRefNodes obj part nodes = case part of
(
	"model": obj.modelNodes = nodes
	"collision": obj.collisionNodes = nodes
	"physics": obj.physicsNodes = nodes
)

-- Points before version 2 listed their dummies: out of the lists first, then linked
fn moveListedDummies obj =
(
	local physicsPoints = for n in obj.physicsNodes where isPhysicsTagContainer n collect n
	local radiusHelpers = for n in obj.memberNodes where isValidNode n and classOf n == InfluenceHelper \
		and matchPattern n.name pattern:"*.boundingRadius" collect n
	local dummies = physicsPoints + radiusHelpers
	for p in physicsPoints do
		for n in p.physicsNodes where isValidNode n do append dummies n
	obj.memberNodes = for n in obj.memberNodes where isValidNode n and findItem dummies n == 0 collect n
	obj.physicsNodes = #()
	local owner = if obj.tagGroup == "vehicle" then obj else undefined
	for p in physicsPoints do placePhysicsPoint p owner
	for h in radiusHelpers do placeBoundingRadius h obj
)

-- Older Points get the new definition, their lists filled once from the layers and their dummies linked
fn upgradeObjectTagContainer obj =
(
	if not (hasTagParts obj) do fileIn (rootEngine + "builders\\tag\\object\\object_tag_ca.ms")
	if not (hasTagParts obj) or obj.partsVersion >= 2 then return ok
	with undo off
	(
		if obj.partsVersion < 1 do
			for part in #("model", "collision", "physics") do
			(
				local layers = tagRefLayers part
				local nodes = for n in obj.memberNodes where isValidNode n and findItem layers (baseLayerName n.layer.name) > 0 collect n
				setTagRefNodes obj part nodes
			)
		if not (isPhysicsTagContainer obj) do moveListedDummies obj
		obj.partsVersion = 2
	)
)

-- Below upgradeObjectTagContainer: at startup a function not defined yet is read as a local
-- #(handle, name, tag group, tag file, keys, values, imported nodes still in the scene)
fn tagEditorFields obj =
(
	upgradeObjectTagContainer obj
	-- Mass points moved or resized in the viewport
	syncPhysicsFromScene obj
	local keys = for k in obj.fieldKeys collect k
	local values = for v in obj.fieldValues collect v
	#(obj.inode.handle, obj.name, obj.tagGroup, obj.tagFile, keys, values, (tagContentNodes obj).count)
)

-- Select From Scene filters take only the node, so they read these globals
global tagEditorPickPoint
global tagEditorPickNodes = #()
fn tagEditorCanLink n = n != tagEditorPickPoint and findItem tagEditorPickNodes n == 0
fn tagEditorCanUnlink n = findItem tagEditorPickNodes n > 0
-- Physics links only physics Points, which become children of the vehicle
fn tagEditorCanLinkPhysics n = isPhysicsTagContainer n and n.parent != tagEditorPickPoint

-- Adds scene objects picked in Select From Scene to a reference (undoable). Returns how many
fn tagEditorLinkRef obj part =
(
	tagEditorPickPoint = obj
	tagEditorPickNodes = tagRefNodes obj part
	local canLink = if part == "physics" then tagEditorCanLinkPhysics else tagEditorCanLink
	local picked = selectByName title:("Link to " + part) buttonText:"Link" filter:canLink showHidden:true
	if picked == undefined or picked.count == 0 then return 0
	undo "Link Tag Nodes" on
	(
		if part == "physics" then
		(
			for n in picked do placePhysicsPoint n obj
		)
		else
		(
			setTagRefNodes obj part (tagEditorPickNodes + picked)
			local members = for n in obj.memberNodes where isValidNode n collect n
			for n in picked do appendIfUnique members n
			obj.memberNodes = members
		)
	)
	picked.count
)

-- Takes picked objects out of a reference (undoable); they stay in the scene. Returns how many
fn tagEditorUnlinkRef obj part =
(
	tagEditorPickNodes = if part == "physics" then objectPhysicsPoints obj else tagRefNodes obj part
	if tagEditorPickNodes.count == 0 then return 0
	local picked = selectByName title:("Unlink from " + part) buttonText:"Unlink" filter:tagEditorCanUnlink showHidden:true
	if picked == undefined or picked.count == 0 then return 0
	undo "Unlink Tag Nodes" on
	(
		-- A physics dummy goes back directly under haloCE.Object
		if part == "physics" then
		(
			for n in picked do placePhysicsPoint n undefined
		)
		else
		(
			local kept = for n in tagEditorPickNodes where findItem picked n == 0 collect n
			setTagRefNodes obj part kept
			-- Out of the Point's contents too, unless the other reference still has them
			local others = tagRefNodes obj (if part == "model" then "collision" else "model")
			obj.memberNodes = for n in obj.memberNodes where isValidNode n and (findItem picked n == 0 or findItem others n > 0) collect n
		)
	)
	picked.count
)

-- The tag Point among a reference's nodes (the physics tag of an object), or undefined
fn tagEditorRefTag obj part =
(
	local found = undefined
	if part == "physics" do
		for n in tagRefNodes obj part while found == undefined do
			if isPhysicsTagContainer n do found = n
	found
)

fn tagEditorHasRefTag obj part = tagEditorRefTag obj part != undefined

-- Selects that tag Point, so the editor shows its fields. False when there is none
fn tagEditorOpenRef obj part =
(
	local refTag = tagEditorRefTag obj part
	if refTag == undefined then return false
	if refTag.isHidden do refTag.isHidden = false
	select refTag
	true
)

fn tagEditorSelectRef obj part =
(
	local nodes = tagRefNodes obj part
	if nodes.count > 0 do select nodes
	nodes.count
)

-- Eye button state for those kinds (undefined = all): 0 = no nodes, 1 = all hidden, 2 = some visible
fn tagEditorRefVisibility obj part kinds =
(
	local nodes = tagRefKindNodes obj part kinds
	if nodes.count == 0 then 0 else if (for n in nodes where not n.isHidden collect n).count == 0 then 1 else 2
)

fn tagEditorShowRef obj part visible kinds =
(
	-- Only the nodes that change: each one updates the viewport and the Scene Explorer
	local nodes = for n in tagRefKindNodes obj part kinds where n.isHidden == visible collect n
	if nodes.count > 0 do
	(
		undo "Show/Hide Tag Nodes" on
			for n in nodes do n.isHidden = not visible
		redrawViews()
	)
	nodes.count
)

-- Python never starts from the Point's own panel: Max blocks it there ("Safe Scene Script
-- Execution"), so the editor opens from the selection callback below
global tagEditorPythonReady

fn tagEditorModule =
(
	if tagEditorPythonReady != true do
	(
		local sysPath = (python.import "sys").path
		local corePath = rootEngine + "core"
		-- Checked first: a failed remove prints a ValueError in the Listener even inside try
		if not (sysPath.__contains__ corePath) do sysPath.insert 0 corePath
	)
	local m = python.import "tag_editor"
	tagEditorPythonReady = true
	m
)

-- Opens the editor when an object tag Point is selected and keeps it showing the selection.
-- force:false (selection change) leaves the panel alone if the same Point is still selected
fn tagEditorSelectionChanged force:true =
(
	-- Python only loads once a tag Point is selected
	if tagEditorPythonReady != true and tagEditorSelected() == undefined then return ok
	try ((tagEditorModule()).follow_selection force)
	catch (logger.error "Tag editor failed: {}" args:#(getCurrentException()))
)

-- Before a new, reset or opened scene: closes the editor and the players (if Python loaded)
fn tagEditorCloseAll =
(
	if tagEditorPythonReady != true then return ok
	try ((tagEditorModule()).close_all())
	catch (logger.error "Tag editor failed to close: {}" args:#(getCurrentException()))
)

-- The editor's "Export Tag..." button (tagEditorExport)
fileIn (rootEngine + "builders\\tag\\object\\export_tag.ms")
-- Change colors shown on the model's materials (applyObjectChangeColors)
fileIn (rootEngine + "builders\\tag\\object\\change_colors.ms")
-- Shader tag fields on GlyphFX materials: after change_colors.ms (uses it), before shader_permutation.ms
fileIn (rootEngine + "builders\\tag\\shared\\shader_tag_ca.ms")
-- Bitmap index of the model's shaders (applyObjectShaderPermutation)
fileIn (rootEngine + "builders\\tag\\object\\shader_permutation.ms")
-- Bounding radius helper (createBoundingRadiusHelper, applyObjectBoundingRadius, tagEditorAddBoundingRadius)
fileIn (rootEngine + "builders\\tag\\object\\bounding_radius.ms")
-- Animation Player (animPlayerOpen, animPlayerApply, animPlayerStop)
fileIn (rootEngine + "builders\\tag\\model_animations\\animation_player.ms")

-- Loaded at startup (shared\init.ms), so this works in every scene
callbacks.removeScripts id:#hceTagEditor
callbacks.addScript #selectionSetChanged "tagEditorSelectionChanged force:false" id:#hceTagEditor
for e in #(#sceneUndo, #sceneRedo, #filePostOpen, #systemPostReset, #systemPostNew) do
	callbacks.addScript e "tagEditorSelectionChanged()" id:#hceTagEditor
-- "Pre": the player's Stop still restores the old scene, not the new one's timeline
for e in #(#filePreOpen, #systemPreReset, #systemPreNew) do
	callbacks.addScript e "tagEditorCloseAll()" id:#hceTagEditor

scriptName = getFilenameFile (getThisScriptFilename()) + getFilenameType (getThisScriptFilename())
logger.info "{} loaded." args:#(scriptName)
