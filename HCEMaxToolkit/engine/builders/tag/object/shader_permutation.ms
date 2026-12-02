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

-- Bitmap index of an object's shaders, as the game (actors.c, objects.c): the actor variant's
-- when not 0, else the object's when not 0, else each gbxmodel shader's own (shader_tag_ca.ms).

-- The forced index field of a tag Point: "unit.object.forced shader permutation index" on an
-- object, "forced shader permutation" on an actor variant (not one inside a block). 0 if none
fn _forcedPermutationField obj =
(
	local forced = 0
	local keys = obj.fieldKeys
	for i = 1 to keys.count where matchPattern keys[i] pattern:"*forced shader permutation*" and findString keys[i] "[" == undefined do
		forced = obj.fieldValues[i] as integer
	if forced == undefined then 0 else forced
)

fn _applyShaderPermutationToObject obj =
(
	local forced = _forcedPermutationField obj
	-- An actor variant replaces it when not 0 (actors.c)
	local variant = actorVariantPointOf obj
	if variant != undefined do
	(
		local variantForced = _forcedPermutationField variant
		if variantForced != 0 do forced = variantForced
	)

	local materials = #()
	for n in obj.memberNodes where isValidNode n and n.material != undefined do collectSubMaterials n.material materials
	local changed = false
	with undo off
	(
		for mat in materials where hasShaderTagFields mat do
		(
			if mat.forcedPermutation != forced do mat.forcedPermutation = forced
			if applyShaderPermutationIndex mat do changed = true
		)
	)
	if changed do redrawViews()
	forced
)

-- Stores the forced index on the materials of the Point's imported nodes (an actor variant's: of
-- its unit and weapon) and shows it on their cubemaps. Returns it
fn applyObjectShaderPermutation obj =
(
	if not (isObjectTagContainer obj) then return 0
	if obj.tagGroup != "actor_variant" then return _applyShaderPermutationToObject obj
	for c in obj.children where isObjectTagContainer c do _applyShaderPermutationToObject c
	_forcedPermutationField obj
)

scriptName = getFilenameFile (getThisScriptFilename()) + getFilenameType (getThisScriptFilename())
logger.info "{} loaded." args:#(scriptName)
