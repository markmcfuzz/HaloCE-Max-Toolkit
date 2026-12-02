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

-- Shows an object's change colors on its GlyphFX materials: shader_transparent_generic gets all
-- four (ChangeColorA-D), shader_model the one its source points to (see materialChangeColorSlots).

-- "0.34 0.40 0.14" (0-1) -> Max color; white when it can't be read
fn tagTextToColor text =
(
	local p = filterString text " "
	if p.count < 3 then return white
	local c = for i = 1 to 3 collect (p[i] as float)
	if findItem c undefined > 0 then return white
	color ((amax 0 (amin 1 c[1])) * 255) ((amax 0 (amin 1 c[2])) * 255) ((amax 0 (amin 1 c[3])) * 255)
)

-- Element count of a block key; 0 when missing
fn fieldCount fields key =
(
	local n = if hasDictValue fields key then fields[key] as integer else undefined
	if n == undefined then 0 else n
)

-- Color of change color index (0 = A): the first permutation's lower bound when it has
-- permutations, else its own lower bound
fn objectChangeColor fields blockKey index =
(
	local prefix = blockKey + "[" + (index as string) + "]."
	local colorKey = prefix + "color lower bound"
	if (fieldCount fields (prefix + "permutations")) > 0 do
		colorKey = prefix + "permutations[0].color lower bound"
	if hasDictValue fields colorKey then tagTextToColor fields[colorKey] else white
)

-- Where a GlyphFX material keeps its parameters: the OSL map in the Diffuse of an OSL material
-- (also behind a "Map Output Selector"), the material itself for a DirectX one
fn glyphFxParamHolder mat =
(
	if classOf mat != StandardMaterial then return mat
	local d = mat.diffuseMap
	if d != undefined and classOf d == MultiOutputChannelTexmapToTexmap do d = d.sourceMap
	if d != undefined and classOf d == OSLMap then d else mat
)

-- The .fx or .osl file of a GlyphFX material (named after its shader type); undefined otherwise
fn glyphFxEffectFile mat =
(
	if classOf mat == DirectX_9_Shader then return mat.effectfile
	local h = glyphFxParamHolder mat
	if classOf h == OSLMap then h.OSLPath else undefined
)

-- Change color parameters of a GlyphFX material: #(#(parameter, source 1=A .. 4=D, 0 none), ...).
-- Empty for materials without change color. m: its parameter holder (glyphFxParamHolder)
fn materialChangeColorSlots m =
(
	if isProperty m #ChangeColorA then
		return #(#(#ChangeColorA, 1), #(#ChangeColorB, 2), #(#ChangeColorC, 3), #(#ChangeColorD, 4))
	if isProperty m #ObjectColorA then
		return #(#(#ObjectColorA, 1), #(#ObjectColorB, 2), #(#ObjectColorC, 3), #(#ObjectColorD, 4))
	if isProperty m #ChangeColor and isProperty m #ChangeColorSource then
		return #(#(#ChangeColor, m.ChangeColorSource))
	#()
)

-- A material and every material inside it (Multi/Sub-Object)
fn collectSubMaterials mat out =
(
	if mat != undefined and appendIfUnique out mat do
		for i = 1 to getNumSubMtls mat do collectSubMaterials (getSubMtl mat i) out
	out
)

-- Fields of a tag Point: key -> text
fn objectFieldDict obj =
(
	local fields = Dictionary #string
	local keys = obj.fieldKeys
	local values = obj.fieldValues
	for i = 1 to keys.count do fields[keys[i]] = values[i]
	fields
)

-- The actor variant Point above a unit's Point (variant_point.ms); undefined for its weapon
-- or an object without one
fn actorVariantPointOf obj =
(
	local p = obj.parent
	if obj.tagGroup == "weapon" or not (isObjectTagContainer p) or p.tagGroup != "actor_variant" then undefined else p
)

fn _applyChangeColorsToObject obj =
(
	local fields = objectFieldDict obj

	-- The object's block ("unit.object.change colors"), not one inside another block
	local blockKey = undefined
	for k in fields.keys where blockKey == undefined and matchPattern k pattern:"*change colors" and findString k "[" == undefined do
		blockKey = k
	local count = if blockKey == undefined then 0 else fieldCount fields blockKey
	-- A to D; white when the object has fewer
	local colors = #()
	for i = 1 to 4 do append colors (if i <= count then objectChangeColor fields blockKey (i - 1) else white)
	-- An actor variant replaces the first ones with its lower bounds (the game picks between both)
	local variant = actorVariantPointOf obj
	if variant != undefined do
	(
		local variantFields = objectFieldDict variant
		for i = 1 to (amin (fieldCount variantFields "change colors") 4) do
			colors[i] = objectChangeColor variantFields "change colors" (i - 1)
	)

	local nodes = for n in obj.memberNodes where isValidNode n and n.material != undefined collect n
	local materials = #()
	for n in nodes do collectSubMaterials n.material materials
	local changed = 0
	with undo off
	(
		for mat in materials do
		(
			local m = glyphFxParamHolder mat
			local matChanged = false
			for slot in materialChangeColorSlots m do
			(
				local source = slot[2]
				local c = if source >= 1 and source <= 4 then colors[source] else white
				-- Only when it changed: refreshing the viewport on every selection would be slow
				if ((getProperty m slot[1]) as string) != (c as string) do
				(
					setProperty m slot[1] c
					matChanged = true
				)
			)
			if matChanged do
			(
				notifyDependents m
				changed += 1
			)
		)
		-- The viewport keeps the old DirectX material until it is assigned again
		if changed > 0 do
		(
			for n in nodes do n.material = n.material
			redrawViews()
		)
	)
	changed
)

-- Updates the materials of the Point's imported nodes (an actor variant's: of its unit and weapon);
-- none (0) or a missing change color is white. Returns how many materials changed
fn applyObjectChangeColors obj =
(
	if not (isObjectTagContainer obj) then return 0
	if obj.tagGroup != "actor_variant" then return _applyChangeColorsToObject obj
	local changed = 0
	for c in obj.children where isObjectTagContainer c do changed += _applyChangeColorsToObject c
	changed
)

scriptName = getFilenameFile (getThisScriptFilename()) + getFilenameType (getThisScriptFilename())
logger.info "{} loaded." args:#(scriptName)
