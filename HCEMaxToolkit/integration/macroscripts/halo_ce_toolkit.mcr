------------------------------------------------------------------------------
--	Copyright (C) 2025 - Present Mark McFuzz (mailto:mark.mcfuzz@gmail.com)				
--	This program is free software; you can redistribute it and/or modify it	
--	under the terms of the GNU General Public License as published by the	
--	Free Software Foundation; either version 2 of the License, or (at your	
--	option) any later version. This program is distributed in the hope that	
--	it will be useful, but WITHOUT ANY WARRANTY; without even the implied	
--	warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See	
--	the GNU General Public License for more details. A full copy of this	
--	license is available at http://www.gnu.org/licenses/gpl.txt.
------------------------------------------------------------------------------

macroScript ImportGBX
    category: "Halo CE"
    toolTip: "GBX-Model"
(
    on execute do 
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\import_gbxmodel.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

macroScript ImportRWModel
    category: "Halo CE"
    toolTip: "RW-Model"
(
    on execute do
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\import_rwmodel.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

macroScript ExportRWModel
    category: "Halo CE"
    toolTip: "RW-Model"
(
    on execute do
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\export_rwmodel.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

macroScript ImportCollisionGeometry
    category: "Halo CE"
    toolTip: "Model Collision Geometry"
(
    on execute do 
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\import_collision.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

macroScript ImportPhysics
    category: "Halo CE"
    toolTip: "Physics"
(
    on execute do 
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\import_physics.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

macroScript ImportObject
    category: "Halo CE"
    toolTip: "Object"
(
    on execute do 
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\import_object.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

macroScript ImportCameraTrack
    category: "Halo CE"
    toolTip: "Camera Track"
(
    on execute do 
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\import_camera_track.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

macroScript ImportAnimationData
    category: "Halo CE"
    toolTip: "Jointed Model Animation (JMA)"
(
    on execute do 
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\import_jma.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

macroScript ImportJMS
    category: "Halo CE"
    toolTip: "Jointed Model Skeleton (JMS)"
(
    on execute do 
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\import_jms.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

macroScript ImportStructureBSP
    category: "Halo CE"
    toolTip: "Scenario Structure BSP"
(
    on execute do 
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\import_structure_bsp.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

macroScript ImportModelAnimations
    category: "Halo CE"
    toolTip: "Model Animations"
(
    on execute do
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\import_model_animations.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

macroScript ImportActorVariant
    category: "Halo CE"
    toolTip: "Actor Variant"
(
    on execute do
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\import_actor_variant.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

-- Export Scripts

macroScript ExportJointedModelAnimation
    category: "Halo CE"
    toolTip: "Jointed Model Animation (JMA)"
(
    on execute do 
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\export_jma.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

macroScript ExportJMS
    category: "Halo CE"
    toolTip: "Jointed Model Skeleton (JMS)"
(
    on execute do 
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\export_jms.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

macroScript ExportCameraTrack
    category: "Halo CE"
    toolTip: "Camera Track Tag"
(
    on execute do 
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\export_camera_track.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

-- Tools
macroScript SphereToHaloMarkerHelper
    category: "Halo CE"
    toolTip: "Sphere to Helper Converter"
(
    on execute do 
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\tool_sphere_to_helper.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

macroScript H5AnimationsImporter
    category: "Halo CE"
    toolTip: "H5 Animation Tool"
(
    on execute do
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\tool_h5_animations.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

macroScript NodeRenamer
    category: "Halo CE"
    toolTip: "Node Renamer"
(
    on execute do
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\tool_node_renamer.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

macroScript SkinBoneLimiter
    category: "Halo CE"
    toolTip: "Bone Weight Limiter"
(
    on execute do
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\tool_skin_bone_limiter.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

--macroScript QuickSkin
--    category: "Halo CE"
--    toolTip: "Quick Skin"
--(
--    on execute do
--    (
--        local thisScript = getThisScriptFilename()
--        local leafPath = pathConfig.removePathLeaf thisScript
--        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
--        local scriptPath = pluginRoot + "\\engine\\tool_quick_skin.ms"
--        if doesFileExist scriptPath then
--        (
--            fileIn scriptPath
--        )
--        else
--        (
--            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
--        )
--    )
--)

macroScript Retargeting
    category: "Halo CE"
    toolTip: "Retargeting"
(
    on execute do
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\tool_retargeting.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

macroScript NewObjectTag
    category: "Halo CE"
    toolTip: "Create Object Tag"
(
    on execute do
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\tool_new_object.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

macroScript NewPhysicsTag
    category: "Halo CE"
    toolTip: "Create Physics Tag"
(
    on execute do
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\tool_new_physics.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

macroScript PackedUvFixer
    category: "Halo CE"
    toolTip: "Packed UV Fixer"
(
    on execute do
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\tool_packed_uv_fixer.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

macroScript CameraTrackGenerator
    category: "Halo CE"
    toolTip: "Camera Track Builder"
(
    on execute do
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\tool_camera_track_generator.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

macroScript BuildShaders
    category: "Halo CE"
    toolTip: "Shaders"
(
    on execute do
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\tool_build_shaders.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

-- Settings

macroScript HCEMaxToolkitSettings
    category: "Halo CE"
    toolTip: "Settings"
(
    on execute do 
    (
        local thisScript = getThisScriptFilename()
        local leafPath = pathConfig.removePathLeaf thisScript
        local pluginRoot = pathConfig.removePathLeaf (getFilenamePath leafPath)
        local scriptPath = pluginRoot + "\\engine\\settings.ms"
        if doesFileExist scriptPath then
        (
            fileIn scriptPath
        )
        else
        (
            messageBox ("Script file not found:\n" + scriptPath) title:"Error"
        )
    )
)

-- Hotkey only (Customize > Hotkey Editor), no menu entry: same as Settings > Show Marker / Node Names

macroScript ToggleMarkerNames
    category: "Halo CE"
    toolTip: "Toggle Marker Names"
(
    on isChecked do showMarkerNames == true
    on execute do if setShowMarkerNames != undefined do setShowMarkerNames (showMarkerNames != true)
)

macroScript ToggleNodeNames
    category: "Halo CE"
    toolTip: "Toggle Node Names"
(
    on isChecked do showNodeNames == true
    on execute do if setShowNodeNames != undefined do setShowNodeNames (showNodeNames != true)
)
