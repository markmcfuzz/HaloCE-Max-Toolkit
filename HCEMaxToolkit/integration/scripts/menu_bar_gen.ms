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

-- Menu callback function that contains our custom menu code
function menuCallback =
(
    -- Retrieve the menu manager, that's currently loading the menu structure, from the callback parameters
    local menuMgr = callbacks.notificationParam()
    -- Append our new test menu to the 3dsMax main menubar
    local mainMenuBar = menuMgr.mainMenuBar
    local mainMenu = mainMenuBar.CreateSubMenu "F8FFB827-741C-4A81-8C89-BBF856DCF56D" "Halo CE Toolkit"
    local importMenu = mainMenu.CreateSubMenu "7F3E8E53-4127-4CBA-B6B1-18371C025102" "Import"
    local separatorA = mainMenu.CreateSeparator("9C5CD48A-13C7-4DF1-96BC-9BC7B34FE710")
    local exportMenu = mainMenu.CreateSubMenu "7CA87C65-7C87-466F-9B19-FD69CEBB07ED" "Export"
    local separatorA = mainMenu.CreateSeparator("CB9A97AC-16FA-4EBF-9BB6-7A7ABA07EA4F")
    local toolsMenu = mainMenu.CreateSubMenu "05038BDC-3AFB-4279-BBFD-655AAACF8B1B" "Tools"
    -- Add our test macro script action item to our menu
    local macroScriptTableId = 647394
    -- Our action identifier for the test action is the with '`' concatinated string of our macro script name and category
    -- Add Import submenus: tags and source files (JMS / JMA)
    local importTagMenu = importMenu.CreateSubMenu "3E9A41C7-6B2D-4F58-A1E3-8C47D09B5F26" "Tag"
    local importSourceMenu = importMenu.CreateSubMenu "C51D7E08-92AF-4B36-8E1C-5A0F3B6D2E94" "Source"
    local importJmsId = "ImportJMS`Halo CE"
    local importAnimDataId = "ImportAnimationData`Halo CE"
    local importGbxId = "ImportGBX`Halo CE"
    local importCollisionId = "ImportCollisionGeometry`Halo CE"
    local importPhysicsId = "ImportPhysics`Halo CE"
    local importObjectId = "ImportObject`Halo CE"
    local importCameraTrackId = "ImportCameraTrack`Halo CE"
    local importStructureBspId = "ImportStructureBSP`Halo CE"
    local importModelAnimationsId = "ImportModelAnimations`Halo CE"
    local importActorVariantId = "ImportActorVariant`Halo CE"
    local importRwModelId = "ImportRWModel`Halo CE"
    -- Actions in alphabetical order of their menu label
    importTagMenu.CreateAction "7E2F9B64-3A1C-4D85-9C0E-6B4A8F1D2E37" macroScriptTableId importActorVariantId
    importTagMenu.CreateAction "1A2B3C4D-5E6F-7081-92A3-B4C5D6E7F809" macroScriptTableId importCameraTrackId
    importTagMenu.CreateAction "ADB41E81-D249-4539-8F5B-2406E02D8352" macroScriptTableId importGbxId
    importTagMenu.CreateAction "8D5C3E1A-46B7-4F92-B0E8-2A9C7D14F6B3" macroScriptTableId importModelAnimationsId
    importTagMenu.CreateAction "3C4D1F2E-1C7C-4D2C-8F1E-4F6D1E2B8C9A" macroScriptTableId importCollisionId
    importTagMenu.CreateAction "B66A2CC0-42DD-4D53-A827-E61EE38CCFD4" macroScriptTableId importObjectId
    importTagMenu.CreateAction "5F6A7B8C-9D0E-4F1A-8B2C-3D4E5F6A7B8C" macroScriptTableId importPhysicsId
    importTagMenu.CreateAction "16509798-252A-4183-9B34-61D13A4B1BF4" macroScriptTableId importRwModelId
    importTagMenu.CreateAction "2B3C4D5E-6F70-8192-A3B4-C5D6E7F8091B" macroScriptTableId importStructureBspId
    importSourceMenu.CreateAction "EFD414B5-0B36-4092-BE7E-39D785F91B05" macroScriptTableId importAnimDataId
    importSourceMenu.CreateAction "2B3C4D5E-6F70-8192-A3B4-C5D6E7F8091A" macroScriptTableId importJmsId

    -- Add Export submenu actions (alphabetical)
    local exportJmsId = "ExportJMS`Halo CE"
    local exportJmaId = "ExportJointedModelAnimation`Halo CE"
    local exportCameraTrackId = "ExportCameraTrack`Halo CE"
    local exportRwModelId = "ExportRWModel`Halo CE"
    local buildShadersId = "BuildShaders`Halo CE"
    exportMenu.CreateAction "0A1B2C3D-4E5F-6071-8293-A4B5C6D7E8F9" macroScriptTableId exportCameraTrackId
    exportMenu.CreateAction "6F5E4D3C-2B1A-0D9C-8B7A-6E5F4D3C2B1A" macroScriptTableId exportJmaId
    exportMenu.CreateAction "9A8B7C6D-5E4F-3A2B-1C0D-EF1A2B3C4D5E" macroScriptTableId exportJmsId
    exportMenu.CreateAction "C4E1A7B2-5D93-4F68-A0B1-7E2C9D4F3A85" macroScriptTableId exportRwModelId
    exportMenu.CreateAction "6B1F2C3D-8E4A-4F5B-9C6D-7E8F9A0B1C2D" macroScriptTableId buildShadersId
    
    -- Add Tools submenus, grouped by target game
    local toolsHceMenu = toolsMenu.CreateSubMenu "91D68F7F-7A26-4A02-9A20-B9CCBFA76A94" "HCE"
    local toolsCerMenu = toolsMenu.CreateSubMenu "487BBA51-2199-4549-A640-42A65AAB0834" "CER"
    local toolsH5Menu = toolsMenu.CreateSubMenu "C8D0D409-B6B3-47E0-9C78-4C1DDEE07F10" "H5"
    
    -- Add Tools > HCE actions
    local sphereToHaloHelperId = "SphereToHaloMarkerHelper`Halo CE"
    local nodeRenamerId = "NodeRenamer`Halo CE"
    local skinBoneLimiterId = "SkinBoneLimiter`Halo CE"
    --local quickSkinId = "QuickSkin`Halo CE"
    local cameraTrackGeneratorId = "CameraTrackGenerator`Halo CE"
    local retargetingId = "Retargeting`Halo CE"
    local newObjectTagId = "NewObjectTag`Halo CE"
    local newPhysicsTagId = "NewPhysicsTag`Halo CE"
    -- Alphabetical order of the menu label
    toolsHceMenu.CreateAction "742D1CC2-B20B-4A02-BC6D-07840785E430" macroScriptTableId skinBoneLimiterId
    toolsHceMenu.CreateAction "1EED9B0E-55BC-4054-A1E7-398370A8A898" macroScriptTableId cameraTrackGeneratorId
    toolsHceMenu.CreateAction "E1B7C9A2-5D34-4F86-9C0B-7A2E6D18F453" macroScriptTableId newObjectTagId
    toolsHceMenu.CreateAction "A50144FA-4688-4897-B8EA-E83AE3614DEE" macroScriptTableId newPhysicsTagId
    toolsHceMenu.CreateAction "2FFD9520-7961-4575-B7BE-C8673365D395" macroScriptTableId nodeRenamerId
    --toolsHceMenu.CreateAction "A6144B9D-A019-4F36-9844-77A1F706B556" macroScriptTableId quickSkinId
    toolsHceMenu.CreateAction "51891738-CBF2-4468-ACE3-F0EAD2094B0B" macroScriptTableId retargetingId
    toolsHceMenu.CreateAction "05C59238-B2A9-47D1-BA72-A781492FEDB4" macroScriptTableId sphereToHaloHelperId
    
    -- Add Tools > CER actions
    local packedUvFixerId = "PackedUvFixer`Halo CE"
    toolsCerMenu.CreateAction "2A10A667-0476-48F8-94D8-18ADCC54B254" macroScriptTableId packedUvFixerId
    
    -- Add Tools > H5 actions
    local h5AnimationsImporterId = "H5AnimationsImporter`Halo CE"
    toolsH5Menu.CreateAction "4D2A9E61-7B3C-4F85-A0D2-6C1E8B5F3A97" macroScriptTableId h5AnimationsImporterId
    
    -- Add Settings action (direct item on main menu, not a submenu)
    local separatorB = mainMenu.CreateSeparator("A1B2C3D4-E5F6-7890-ABCD-EF1234567890")
    local settingsId = "HCEMaxToolkitSettings`Halo CE"
    mainMenu.CreateAction "12345678-9ABC-DEF0-1234-56789ABCDEF0" macroScriptTableId settingsId
)
-- Register our menu creation callback so that it can be executed whenever the menu structure is evaluated.
callbacks.removeScripts id:#haloceToolkitMenu
callbacks.addScript #cuiRegisterMenus menuCallback id:#haloceToolkitMenu

