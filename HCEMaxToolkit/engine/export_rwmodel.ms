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

clearListener()
gc light:true

scriptName = getFilenameFile (getThisScriptFilename())
logger.loadConfig callerScriptName:scriptName

logger.log "=== EXPORTING RW MODEL ==="

-- The JMS exporter's scene helpers: nodes, transforms, validation
include "formats\\jms\\jms_struct.ms"
include "formats\\jms\\validate_scene.ms"
include "formats\\jms\\process_cat.ms"
include "formats\\jms\\process_scene.ms"
include "builders\\tag\\rwmodel\\export_scene.ms"

fn ExportRwModel =
(
	-- A marker may go on any node in an rwmodel
	local errors = for e in validateSceneForExport() where not (matchPattern e pattern:"Markers linked to nodes without geometry*") collect e
	if errors.count > 0 then
	(
		local text = "Cannot export the rwmodel. Please fix the following issues:\n\n"
		for i = 1 to errors.count do
			text += errors[i] + (if i < errors.count then "\n\n========================================\n\n" else "")
		messageBox text title:"RW Model Export Failed" beep:false
		return false
	)

	local fileName = if maxFileName != "" then getFilenameFile maxFileName else "untitled"
	local tagPath = getSaveFileName \
		caption:"Export RW Model Tag" \
		types:"RW Model (*.rwmodel)|*.rwmodel|All Files (*.*)|*.*" \
		filename:(fileName + ".rwmodel") \
		historyCategory:"HaloCERWModel"
	if tagPath == undefined then
	(
		logger.warn "Export cancelled by user.\n"
		return false
	)
	if toLower (getFilenameType tagPath) != ".rwmodel" do tagPath += ".rwmodel"

	local startTime = timestamp()
	-- Undo off: the export leaves the scene as it was, and skinOps reads are much faster
	local problem = with undo off (exportRWModelScene tagPath)
	local elapsedTime = (timestamp() - startTime) / 1000.0
	if problem != "" then
	(
		messageBox ("The rwmodel was not exported:\n\n" + problem) title:"RW Model Export Failed" beep:false
		return false
	)

	logger.log "=== EXPORT SUMMARY ==="
	logger.info "Written: '{}' in {} seconds" args:#(tagPath, formattedPrint elapsedTime format:".3f")
	logger.log "RW Model export complete\n\n"
	if configManager.getBool "feedback" "show_completion_dialogs" true do
		messageBox ("RW Model exported successfully!\n\n" + \
			"File: " + (filenameFromPath tagPath) + "\n" + \
			"Time: " + (formattedPrint elapsedTime format:".3f") + " seconds") \
			title:"Export Complete" beep:false
	true
)

-- Tests set importerNoAutoRun = true to load these functions without exporting.
global importerNoAutoRun
if importerNoAutoRun != true do ExportRwModel()
