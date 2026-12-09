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

logger.log "=== IMPORTING RW MODEL ==="

-- The gbxmodel builder first: nodes, markers and materials come from it
include "builders\\tag\\gbxmodel\\model_data.ms"
include "builders\\tag\\gbxmodel\\lua_reader.ms"
include "builders\\tag\\shared\\shader_resolver.ms"
include "builders\\tag\\shared\\dx_material_builder.ms"
include "builders\\tag\\shared\\viewport_material.ms"
include "builders\\tag\\gbxmodel\\build_scene.ms"
include "builders\\tag\\rwmodel\\lua_reader.ms"
include "builders\\tag\\rwmodel\\build_scene.ms"

fn isRwModelTag tagPath = (getTagClass tagPath) == "mod3"

-- Imports one file without dialogs. Returns the created meshes, or undefined on failure.
fn importRwModelFile rwModelFile =
(
    if not (isRwModelTag rwModelFile) then
    (
        logger.error "Not an rwmodel tag: '{}'" args:#(rwModelFile)
        return undefined
    )

    local readStartTime = timestamp()
    local model = readRwModelWithLua rwModelFile
    if model == undefined then return undefined
    logger.info "Reading: {} seconds" args:#((timestamp() - readStartTime) / 1000.0)

    logger.log "=== BUILDING RW MODEL ==="
    local buildStartTime = timestamp()
    -- Undo off: with undo on, every skinOps call got ~15x slower
    local createdMeshes = with undo off (buildRWModelMesh model (getFilenameFile rwModelFile) rwModelFile)
    logger.info "Scene building: {} seconds" args:#((timestamp() - buildStartTime) / 1000.0)

    completeRedraw()
    createdMeshes
)

fn ImportRwModel =
(
    local rwModelFile = getOpenFileName \
        caption:"Select RW Model Tag" \
        types:"RW Model (*.rwmodel)|*.rwmodel|All Files (*.*)|*.*" \
        historyCategory:"HaloCERWModel"

    if rwModelFile == undefined then
    (
        logger.warn "Import cancelled by user.\n"
        return undefined
    )

    if not (isRwModelTag rwModelFile) then
    (
        messageBox "Not an rwmodel tag!" title:"Import Failed"
        return undefined
    )

    local startTime = timestamp()
    local createdMeshes = importRwModelFile rwModelFile
    local elapsedTime = (timestamp() - startTime) / 1000.0

    if createdMeshes == undefined then
    (
        messageBox "Failed to read the rwmodel tag!" title:"Import Failed"
        return undefined
    )

    logger.log "=== IMPORT SUMMARY ==="
    logger.info "Total time: {} seconds" args:#(elapsedTime)
    logger.log "RW Model import complete\n\n"

    if configManager.getBool "feedback" "show_completion_dialogs" true and createdMeshes.count > 0 then
    (
        messageBox ("Model imported successfully!\n\n" + \
                    "File: " + (filenameFromPath rwModelFile) + "\n" + \
                    "Meshes created: " + createdMeshes.count as string + "\n" + \
                    "Time: " + (formattedPrint elapsedTime format:".3f") + " seconds") \
                    title:"Import Complete" \
                    beep:false
    )
    createdMeshes
)

-- Tests set importerNoAutoRun = true to load these functions without importing.
global importerNoAutoRun
if importerNoAutoRun != true do ImportRwModel()
