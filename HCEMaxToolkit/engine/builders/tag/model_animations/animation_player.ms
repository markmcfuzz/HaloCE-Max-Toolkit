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

-- Animation Player (engine\core\tag_editor\player.py): every animation of a model_animations
-- tag is decoded once by lua\importers\animation_player.lua; a picked one goes as keys on the
-- bones of an object tag Point's model, or (obj undefined: Import > Tag > Model Animations) on
-- the scene nodes with the same names. Loaded by tag_editor.ms (uses tagRefNodes).

struct AnimPlayerTagData (tagPath, modDate, dataPath, nodeNames, names, exts, frameCounts, nodeCounts, moves, offsets)
global animPlayerTag = undefined

-- Decodes the tag (one LuaJIT run), unless it is the one already loaded. Returns an
-- AnimPlayerTagData (also in animPlayerTag), or undefined on error (see the log)
fn animPlayerLoadTag tagPath =
(
	local modDate = getFileModDate tagPath
	if animPlayerTag != undefined and animPlayerTag.tagPath == tagPath and animPlayerTag.modDate == modDate \
		and doesFileExist animPlayerTag.dataPath then return animPlayerTag
	animPlayerTag = undefined
	local f = luaExportTag "animation_player" 2 tagPath
	if f == undefined then return undefined
	local nodeCount = luaReadInt f
	local nodeNames = for i = 1 to nodeCount collect readString f
	local count = luaReadInt f
	local names = #()
	local exts = #()
	local frameCounts = #()
	local nodeCounts = #()
	local moves = #()
	for i = 1 to count do
	(
		append names (readString f)
		append exts (readString f)
		append frameCounts (luaReadInt f)
		append nodeCounts (luaReadInt f)
		append moves ((luaReadInt f) == 1)
	)
	local messageCount = luaReadInt f
	for i = 1 to messageCount do
	(
		local level = luaReadInt f
		local text = readString f
		if level >= 2 then logger.warn "{}" args:#(text) else logger.debug "{}" args:#(text)
	)
	-- The poses follow: 8 floats (32 bytes) per node and frame, then 12 bytes per frame if it moves
	local offsets = #()
	local offset = ftell f
	for i = 1 to count do
	(
		append offsets offset
		offset += frameCounts[i] * nodeCounts[i] * 32
		if moves[i] do offset += frameCounts[i] * 12
	)
	fclose f
	animPlayerTag = AnimPlayerTagData tagPath:tagPath modDate:modDate dataPath:(luaExportPath "animation_player") \
		nodeNames:nodeNames names:names exts:exts frameCounts:frameCounts nodeCounts:nodeCounts moves:moves offsets:offsets
)

-- True when animation i is a move-front/back/left/right with its own displacement
fn animPlayerHasMove i =
(
	animPlayerTag != undefined and i >= 1 and i <= animPlayerTag.moves.count and animPlayerTag.moves[i]
)

-- Poses of animation i: #(positions, rotations, scales), each per node then frame. Rotations
-- as "in coordsys parent node.rotation" takes them (i, j, k negated, as the JMA importer does)
fn animPlayerRead i inPlace:false =
(
	local data = animPlayerTag
	local frameCount = data.frameCounts[i]
	local nodeCount = data.nodeCounts[i]
	local positions = for n = 1 to nodeCount collect #()
	local rotations = for n = 1 to nodeCount collect #()
	local scales = for n = 1 to nodeCount collect #()
	local f = fopen data.dataPath "rb"
	if f == undefined then return undefined
	fseek f data.offsets[i] #seek_set
	for fr = 1 to frameCount do
		for n = 1 to nodeCount do
		(
			local x = readFloat f
			local y = readFloat f
			local z = readFloat f
			append positions[n] [x, y, z]
			local qi = readFloat f
			local qj = readFloat f
			local qk = readFloat f
			local qw = readFloat f
			append rotations[n] (quat (-qi) (-qj) (-qk) qw)
			append scales[n] (readFloat f)
		)
	-- In place: the root without the animation's displacement (it keeps its turn)
	if inPlace and data.moves[i] do
		for fr = 1 to frameCount do positions[1][fr] = luaReadPoint3 f
	fclose f
	#(positions, rotations, scales)
)

-- Bone name as compared: "_" equals a space, as in getNodeByName ("bip01 l_thigh" = "bip01 l thigh")
fn animPlayerNodeKey nodeName = toLower (substituteString nodeName "_" " ")

-- The Point's model bones for each tag node, by name (undefined when missing or not PRS).
-- Only that model: another object in the scene can have bones with the same names.
-- obj undefined: any scene node with that name, as the JMA importer does
fn animPlayerNodes obj =
(
	if obj == undefined do
	(
		local sceneNodes = for nodeName in animPlayerTag.nodeNames collect
		(
			local n = getNodeByName nodeName
			if n != undefined and classOf n.controller == prs then n else undefined
		)
		return sceneNodes
	)
	local byName = #()
	local modelNodes = #()
	for n in tagRefNodes obj "model" do
	(
		append byName (animPlayerNodeKey n.name)
		append modelNodes n
	)
	for nodeName in animPlayerTag.nodeNames collect
	(
		local i = findItem byName (animPlayerNodeKey nodeName)
		if i > 0 and classOf modelNodes[i].controller == prs then modelNodes[i] else undefined
	)
)

-- Pose and timeline before the player first touched a Point's bones, for Stop.
-- Per Point handle (0 = scene bones): #(nodes, rotations, positions, scales, animation range, slider time)
global animPlayerRestHandles = #()
global animPlayerRestPoses = #()

fn animPlayerRestKey obj = if obj == undefined then 0 else obj.inode.handle

-- Bones hanging from these nodes outside the tag (a held weapon): the weapon IK keys them
fn animPlayerHeldNodes nodes =
(
	local held = #()
	local pending = for n in nodes collect n
	while pending.count > 0 do
	(
		local n = pending[pending.count]
		deleteItem pending pending.count
		for c in n.children where inLayerKind c "Nodes" and classOf c.controller == prs \
			and findItem nodes c == 0 and findItem held c == 0 do
		(
			append held c
			append pending c
		)
	)
	held
)

fn animPlayerSaveRest obj nodes =
(
	if findItem animPlayerRestHandles (animPlayerRestKey obj) > 0 then return ok
	local kept = for n in nodes where n != undefined collect n
	if obj != undefined do join kept (animPlayerHeldNodes kept)
	local rotations = for n in kept collect n.rotation.controller.value
	local positions = for n in kept collect n.position.controller.value
	local scales = for n in kept collect n.scale.controller.value
	append animPlayerRestHandles (animPlayerRestKey obj)
	append animPlayerRestPoses #(kept, rotations, positions, scales, animationRange, sliderTime)
)

-- Handles are reused by the next scene
callbacks.removeScripts id:#hceAnimPlayer
for e in #(#filePostOpen, #systemPostReset, #systemPostNew) do
	callbacks.addScript e "animPlayerRestHandles = #(); animPlayerRestPoses = #()" id:#hceAnimPlayer

-- Bones an earlier animation or the IK keyed and this one doesn't: no keys, back to rest
fn animPlayerResetOthers obj applied =
(
	local rest = animPlayerRestPoses[findItem animPlayerRestHandles (animPlayerRestKey obj)]
	with animate off
		for k = 1 to rest[1].count where isValidNode rest[1][k] and findItem applied rest[1][k] == 0 do
		(
			local n = rest[1][k]
			deleteKeys n.controller #allKeys
			n.rotation.controller.value = rest[2][k]
			n.position.controller.value = rest[3][k]
			n.scale.controller.value = rest[4][k]
		)
)

-- Keys of animation i (1-based) on the Point's bones from frame 0, replacing theirs (not
-- undoable). inPlace: move animations without displacement. Returns ms, or -1 if it can't apply
fn animPlayerApply obj i inPlace:false =
(
	local data = animPlayerTag
	if data == undefined or i < 1 or i > data.names.count then return -1
	if obj != undefined and not (isObjectTagContainer obj) then return -1
	local frameCount = data.frameCounts[i]
	if frameCount == 0 then return -1
	local startTime = timestamp()
	local poses = animPlayerRead i inPlace:inPlace
	local nodes = animPlayerNodes obj
	if poses == undefined then return -1
	animPlayerSaveRest obj nodes
	local inverted = boneKeysInverted nodes
	local applied = for n = 1 to data.nodeCounts[i] where nodes[n] != undefined collect nodes[n]
	stopAnimation()
	with redraw off
	(
		with undo off
		(
			frameRate = 30
			animationRange = interval 0 (frameCount - 1)
			animPlayerResetOthers obj applied
			for n = 1 to data.nodeCounts[i] where nodes[n] != undefined do boneKeysWrite nodes[n] poses[2][n] poses[1][n] poses[3][n] inverted
		)
	)
	sliderTime = 0
	redrawViews()
	timestamp() - startTime
)

-- Removes the player's keys and puts the bones and timeline of rest entry i back
fn animPlayerRestore i =
(
	local rest = animPlayerRestPoses[i]
	with redraw off
	(
		with undo off
		(
			for k = 1 to rest[1].count where isValidNode rest[1][k] do
			(
				local n = rest[1][k]
				deleteKeys n.controller #allKeys
				n.rotation.controller.value = rest[2][k]
				n.position.controller.value = rest[3][k]
				n.scale.controller.value = rest[4][k]
			)
			animationRange = rest[5]
			sliderTime = rest[6]
		)
	)
	deleteItem animPlayerRestHandles i
	deleteItem animPlayerRestPoses i
	redrawViews()
	true
)

-- Stop: back to how the bones were before the player first played on this Point.
-- Returns false when there was nothing to restore
fn animPlayerStop obj =
(
	stopAnimation()
	if obj != undefined and not (isValidNode obj) then return false
	local i = findItem animPlayerRestHandles (animPlayerRestKey obj)
	if i == 0 then return false
	animPlayerRestore i
)

-- When Model Animations closes: its keys stay on the scene bones (it's an import)
fn animPlayerKeepScene =
(
	stopAnimation()
	local i = findItem animPlayerRestHandles 0
	if i > 0 do
	(
		deleteItem animPlayerRestHandles i
		deleteItem animPlayerRestPoses i
	)
	ok
)

-- When the player closes: every Point it played on, also ones deleted meanwhile (their
-- bones are kept in the entry), not the scene bones. Returns how many were restored
fn animPlayerStopAll =
(
	stopAnimation()
	local count = 0
	-- Last to first: the timeline ends as it was before the first one
	for i = animPlayerRestPoses.count to 1 by -1 where animPlayerRestHandles[i] != 0 do
	(
		animPlayerRestore i
		count += 1
	)
	count
)

-- For the panel: #(tag name, names, exts, frame counts, bones found, tag node count, moves),
-- or the error text. obj undefined: the scene bones
fn animPlayerOpen obj tagPath =
(
	if obj != undefined and not (isObjectTagContainer obj) then return "The object tag Point is gone"
	if not (doesFileExist tagPath) then return ("Tag not found: " + tagPath)
	local data = animPlayerLoadTag tagPath
	if data == undefined then return "Could not read the animations (see the Max log)"
	local found = 0
	for n in animPlayerNodes obj where n != undefined do found += 1
	#(filenameFromPath tagPath, data.names, data.exts, data.frameCounts, found, data.nodeNames.count, data.moves)
)

-- Playback, on Max's own timeline. The panel reads this a few times per second:
-- #(current frame, first frame, last frame, playing)
fn animPlayerTimeState = #(sliderTime.frame as integer, animationRange.start.frame as integer, \
	animationRange.end.frame as integer, isAnimPlaying())

fn animPlayerSetFrame f = sliderTime = f

-- speedIndex: 1 = 1/4x, 2 = 1/2x, 3 = 1x, 4 = 2x, 5 = 4x (Max's real-time playback speeds)
fn animPlayerPlay loop speedIndex =
(
	timeConfiguration.realTimePlayback = true
	timeConfiguration.playbackLoop = loop
	timeConfiguration.playbackSpeed = speedIndex
	-- From the start when a non-looping animation already reached its end
	if not loop and sliderTime >= animationRange.end do sliderTime = animationRange.start
	playAnimation immediateReturn:true
)

fn animPlayerPause = stopAnimation()

-- Loop and speed changed while playing apply right away
fn animPlayerSetPlayback loop speedIndex =
(
	timeConfiguration.playbackLoop = loop
	timeConfiguration.playbackSpeed = speedIndex
)

-- Extraction (lua\importers\model_animations.lua)
fileIn (rootEngine + "pipeline\\extract_model_animations\\animation_extractor.ms")

-- "D:\halo\tags\characters\cyborg\cyborg.model_animations" -> "D:\halo\data\characters\cyborg\animations"
fn animPlayerDataFolder tagPath =
(
	local p = substituteString tagPath "/" "\\"
	local tagsAt = findString (toLower p) "\\tags\\"
	if tagsAt == undefined then return undefined
	(substring p 1 tagsAt) + "data\\" + (substring (getFilenamePath p) (tagsAt + 6) -1) + "animations"
)

-- Last folder picked in "Extract to..."
global animPlayerExtractDir
-- Animations the last extraction left out
global animPlayerExtractSkipped = 0

-- indexText: "3,7,12" (1-based). toData: to the tag's data folder, else asks for one.
-- inPlace: as JMM without displacement. Returns the folder, "" if cancelled, undefined on error
fn animPlayerExtract tagPath indexText toData inPlace:false =
(
	local folder = animPlayerDataFolder tagPath
	if not toData do
	(
		local start = if animPlayerExtractDir != undefined then animPlayerExtractDir else folder
		folder = getSavePath caption:"Extract the animations to" initialDir:start
		if folder == undefined then return ""
		animPlayerExtractDir = folder
	)
	if folder == undefined then return undefined
	local counts = #()
	local done = extractModelAnimations tagPath outputDir:folder only:indexText inPlace:inPlace counts:counts
	animPlayerExtractSkipped = if counts.count == 2 then counts[2] else 0
	if done then folder else undefined
)

fn animPlayerExtractInPlace tagPath indexText toData = animPlayerExtract tagPath indexText toData inPlace:true

scriptName = getFilenameFile (getThisScriptFilename()) + getFilenameType (getThisScriptFilename())
logger.info "{} loaded." args:#(scriptName)
