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

-- The actor variant's Point: every field of its tag, edited in the tag editor like an object's.
-- Its unit's and weapon's Points are linked under it (haloCE.Object > actor variant > unit).

-- data: ActorVariantTagData (lua_reader.ms); weaponPoint: undefined when it has none
fn createActorVariantContainer data tagPath unitPoint weaponPoint =
(
	local container = Point name:(filenameFromPath tagPath) size:(unitPoint.size * 1.5) box:true cross:true \
		axistripod:false centermarker:false constantscreensize:true drawontop:true wirecolor:(color 230 130 40)
	custAttributes.add container haloTagAttributeDef
	local tagAttributes = custAttributes.get container haloTagAttributeDef
	tagAttributes.tagGroup = "actor_variant"
	tagAttributes.tagFile = tagPath
	tagAttributes.fieldKeys = data.keys
	tagAttributes.fieldValues = data.values
	tagAttributes.partsVersion = 2
	container.parent = haloObjectRoot()
	(haloLayer "Actor Variant" (haloObjectLayer())).addNode container
	setTransformLockFlags container #all
	-- All of them stay at the origin, so linking moves nothing
	unitPoint.parent = container
	if weaponPoint != undefined do weaponPoint.parent = container
	container
)

scriptName = getFilenameFile (getThisScriptFilename()) + getFilenameType (getThisScriptFilename())
logger.info "{} loaded." args:#(scriptName)
