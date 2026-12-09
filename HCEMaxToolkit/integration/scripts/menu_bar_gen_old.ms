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

fn createHaloCEToolkitMenu =
(
    try (
        local mm = menuMan
        local mainBar = mm.getMainMenuBar()

        -- Remove existing Halo CE menu if it exists
        local existingMenu = undefined
        local itemCount = mainBar.numItems()
        for i = 1 to itemCount do (
            local menuItem = mainBar.getItem i
            if (menuItem != undefined and menuItem.getTitle() == "Halo CE Toolkit") do (
                existingMenu = menuItem
                exit
            )
        )

        if existingMenu != undefined do (
            mainBar.removeItem existingMenu
            print "Removed existing Halo CE Toolkit menu"
        )

        -- Create the main Halo CE Toolkit menu
        local haloMenu = mm.createMenu "Halo CE Toolkit"
        -- Create Import submenu
        local importMenu = mm.createMenu "Import"
        -- Create Export submenu
        local exportMenu = mm.createMenu "Export"
        -- Create Tools submenu
        local toolsMenu = mm.createMenu "Tools"

        -- Function to add macro to menu
        fn addMacroToMenu theMenu macroCategory macroName menuManager displayName: =
        (
            local menuDisplayName = if displayName != undefined then displayName else macroName

            try (
                local actionItem = menuManager.createActionItem macroName macroCategory
                if actionItem != undefined then (
                    theMenu.addItem actionItem -1
                    print ("Successfully added: " + menuDisplayName)
                    return true
                ) else (
                    print ("Failed to create action item for macro: " + macroName)
                    return false
                )
            ) catch (
                print ("Error adding macro '" + macroName + "' to menu: " + getCurrentException())
                return false
            )
        )

        -- Add Import macros: tags and source files (JMS / JMA)
        print "Adding Import macros..."
        local importTagMenu = mm.createMenu "Tag"
        local importSourceMenu = mm.createMenu "Source"
        -- Alphabetical order of the menu label
        addMacroToMenu importTagMenu "Halo CE" "ImportActorVariant" mm displayName:"Actor Variant"
        addMacroToMenu importTagMenu "Halo CE" "ImportCameraTrack" mm displayName:"Camera Track"
        addMacroToMenu importTagMenu "Halo CE" "ImportGBX" mm displayName:"GBX-Model"
        addMacroToMenu importTagMenu "Halo CE" "ImportModelAnimations" mm displayName:"Model Animations"
        addMacroToMenu importTagMenu "Halo CE" "ImportCollisionGeometry" mm displayName:"Model Collision Geometry"
        addMacroToMenu importTagMenu "Halo CE" "ImportObject" mm displayName:"Object"
        addMacroToMenu importTagMenu "Halo CE" "ImportPhysics" mm displayName:"Physics"
        addMacroToMenu importTagMenu "Halo CE" "ImportRWModel" mm displayName:"RW-Model"
        addMacroToMenu importTagMenu "Halo CE" "ImportStructureBSP" mm displayName:"Scenario Structure BSP"
        addMacroToMenu importSourceMenu "Halo CE" "ImportAnimationData" mm displayName:"Jointed Model Animation (JMA)"
        addMacroToMenu importSourceMenu "Halo CE" "ImportJMS" mm displayName:"Jointed Model Skeleton (JMS)"
        importMenu.addItem (mm.createSubMenuItem "Tag" importTagMenu) -1
        importMenu.addItem (mm.createSubMenuItem "Source" importSourceMenu) -1

        -- Add Export macros
        print "Adding Export macros..."
        addMacroToMenu exportMenu "Halo CE" "ExportCameraTrack" mm displayName:"Camera Track"
        addMacroToMenu exportMenu "Halo CE" "ExportJointedModelAnimation" mm displayName:"JMA Animation"
        addMacroToMenu exportMenu "Halo CE" "ExportJMS" mm displayName:"JMS Model"
        addMacroToMenu exportMenu "Halo CE" "ExportRWModel" mm displayName:"RW-Model"
        addMacroToMenu exportMenu "Halo CE" "BuildShaders" mm displayName:"Shaders"

        -- Add Tools macros, grouped by target game
        print "Adding Tools macros..."
        local toolsHceMenu = mm.createMenu "HCE"
        local toolsCerMenu = mm.createMenu "CER"
        local toolsH5Menu = mm.createMenu "H5"

        addMacroToMenu toolsHceMenu "Halo CE" "SkinBoneLimiter" mm displayName:"Bone Weight Limiter"
        addMacroToMenu toolsHceMenu "Halo CE" "CameraTrackGenerator" mm displayName:"Camera Track Builder"
        addMacroToMenu toolsHceMenu "Halo CE" "NewObjectTag" mm displayName:"Create Object Tag"
        addMacroToMenu toolsHceMenu "Halo CE" "NewPhysicsTag" mm displayName:"Create Physics Tag"
        addMacroToMenu toolsHceMenu "Halo CE" "NodeRenamer" mm displayName:"Node Renamer"
        --addMacroToMenu toolsHceMenu "Halo CE" "QuickSkin" mm displayName:"Quick Skin"
        addMacroToMenu toolsHceMenu "Halo CE" "Retargeting" mm displayName:"Retargeting"
        addMacroToMenu toolsHceMenu "Halo CE" "SphereToHaloMarkerHelper" mm displayName:"Sphere to Helper Converter"

        addMacroToMenu toolsCerMenu "Halo CE" "PackedUvFixer" mm displayName:"Packed UV Fixer"

        addMacroToMenu toolsH5Menu "Halo CE" "H5AnimationsImporter" mm displayName:"H5 Animation Tool"

        toolsMenu.addItem (mm.createSubMenuItem "HCE" toolsHceMenu) -1
        toolsMenu.addItem (mm.createSubMenuItem "CER" toolsCerMenu) -1
        toolsMenu.addItem (mm.createSubMenuItem "H5" toolsH5Menu) -1

        -- Add Settings macros
        print "Adding Settings macros..."
        local settingsActionItem = mm.createActionItem "HCEMaxToolkitSettings" "Halo CE"

        -- Add submenus to main menu
        local importSubMenu = mm.createSubMenuItem "Import" importMenu
        local exportSubMenu = mm.createSubMenuItem "Export" exportMenu
        local toolsSubMenu = mm.createSubMenuItem "Tools" toolsMenu
        haloMenu.addItem importSubMenu -1

        -- Add separator between Import and Export
        local separator = mm.createSeparatorItem()
        haloMenu.addItem separator -1

        haloMenu.addItem exportSubMenu -1
        
        haloMenu.addItem separator -1
        
        haloMenu.addItem toolsSubMenu -1

        haloMenu.addItem separator -1

        haloMenu.addItem settingsActionItem -1

        -- Add the main menu to the menu bar
        local mainMenuItem = mm.createSubMenuItem "Halo CE Toolkit" haloMenu
        mainBar.addItem mainMenuItem -1

        -- Update the menu bar to show changes
        mm.updateMenuBar()

        print "Halo CE Toolkit menu created successfully!"
        return true

    ) catch (
        print ("Failed to create Halo CE Toolkit menu: " + getCurrentException())
        return false
    )
)

-- Execute the function to create the menu
createHaloCEToolkitMenu()
