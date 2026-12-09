# Changelog
All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [6.2.3] - 2026-12-08

### Fixed

- **Linking models to a new object tag:** linking scene models to an object made with `Create Object Tag` now works, and the Halo Tag Editor keeps opening when its dummy is selected.

## [6.2.2] - 2026-12-02

### Added

- **Actor variants in the Halo Tag Editor:** see, edit and export every field of an imported actor variant.
- **Xbox Multipurpose Channel Order** (`Settings` > `Import Settings` > `GlyphFX`): imported `shader_model` and `shader_model_extended` show their multipurpose map in Xbox channel order, without changing the tag.
- **RW-Model (beta):** a new model tag (`.rwmodel`) with up to 256 nodes, 4 bones per vertex, 128 regions, 256 permutations, 1024 shaders and up to 8 LODs set by distance in world units.
  - **Import** (`Import` > `Tag` > `RW-Model`): one mesh per LOD of each permutation, with its skin, smoothing groups, normals, markers and materials.
  - **Export** (`Export` > `RW-Model`): the region comes from the mesh's selection set, and the permutation and LOD from its name (`<region> <permutation> lod<n>`). The LOD distances are set on the root node.
  - Objects, weapons, skies and globals accept an RW-Model as their model.

### Changed

- **Actor Variant Importer:** the actor variant gets its own dummy, with its unit and weapon inside it, and it is selected after importing.
- **Actor variant colors and shader permutation:** its `change colors` and `forced shader permutation` are shown on its unit, as in game, and update when you edit them.
- **`shader_surface`:** its tag now has the same layout as in game. Layers, tints, illumination channels and reflections are lists of up to four, and a tint or illumination channel without an entry is not used. `shader_surface` tags made with earlier versions must be exported again.

### Fixed

- **Slow animation playback:** imported models play their animations much faster in the viewport. Shaders without animation no longer slow down every frame.
- **Plasma noise in stripes:** `shader_transparent_plasma` noise maps no longer show horizontal stripes in the viewport.
- **Animation Player missing bones:** animations now move every bone of models whose bone names use `_` instead of spaces (`bip01 l_thigh`), as the JMA importer does.

## [6.2.1] - 2026-12-02

### Added

- **Shader permutations:** models show the same reflection cubemap as in game when their reflection bitmap has several.
  - **GBXModel import:** each shader uses its `permutation` from the model.
  - **Object tags:** `forced shader permutation index` replaces it, and changing it in the Halo Tag Editor updates the viewport.

## [6.2.0] - 2026-12-02

### Added

- **`shader_surface`:** a new shader type with base, blend and normal maps, four detail pairs, color mask, illumination and up to four reflections.
  - Edit all its fields in the **Shaders** tab, with live viewport preview, and export it as a tag.
  - Models that use `shader_surface` tags import with their material.
  - Its fields are grouped into titled sections, and a field that needs a bitmap stays disabled until it has one.
- **Cubemap sequences:** reflection bitmaps with several cubemaps are shown in the viewport.

### Fixed

- **Shaders tab:** editing a field updates the viewport faster.

## [6.1.1] - 2026-11-22

### Added

- **In Place:** play `move` animations without displacement in the Animation Player and Model Animations panels.
- **Extract in place:** extract `move` animations without displacement, to create player animations.
- **Extract All:** extract every animation of a tag from the panel, with its `move` animations in place or not.

### Changed

- **Animation extraction:** a `move` animation is skipped, with a warning, if its other version (`JMA` or `JMM`) is already in the folder.

### Removed

- **Model Animations Extractor:** replaced by **Extract All**.

### Fixed

- **GBXModel import:** textures no longer appear shifted vertically on some models.

## [6.1.0] - 2026-11-21

### Added

- **Physics in the Halo Tag Editor:** view, edit and export physics tags, with their mass points as spheres in the viewport.
- **Create Physics Tag** (`Tools` > `HCE`): create physics from templates that adapt to your model.
  - **Stock vehicles:** Warthog, Scorpion, Ghost, Wraith, Banshee, Pelican, Dropship, Kestrel, Longsword, Lifepod and Gun Turret.
  - **Wheeled vehicles:** from 2 to 12 wheels.
  - **Tracked and hover vehicles.**
  - **Aircraft:** plane, VTOL (Wasp and Hornet) and helicopter (Falcon).
  - **Watercraft:** boat (experimental).
  - **Loose objects:** ball, crate, tire, log and barrel.
- **Fit to Model:** adjust physics made from a template to your model at any time.
- **Vehicle physics:** create a vehicle's physics from its `physics` field and fill in its values automatically.
- **Mass point roles:** choose what each mass point is (tire, tread, wing...) and its values are set for you.

### Changed

- **Physics Importer:** imported physics are now edited in the Halo Tag Editor.
- **Viewport labels:** labels in the same place no longer overlap.
- **Scene organization:** object tags are grouped under a `haloCE.Object` dummy, with their physics and bounding radius inside them.
- **Layers:** objects are sorted into nested layers by type, with their model and collision inside.
- **Linking physics:** drag a physics dummy into its vehicle, or link it from the tag, in any order.
- **Object physics:** only vehicles can have physics.
- **JMA Importer, Animation Player and Actor panel:** animations apply much faster.

### Fixed

- **JMA Importer, Animation Player and Actor panel:** bones no longer spin between frames, which depended on what was played before.
- **Actor panel:** changing animations no longer leaves frames from the previous one on the held weapon.

## [6.0.0] - 2026-11-14

### Added

- **Object Importer** (`Import` > `Tag` > `Object`): imports `biped`, `vehicle`, `weapon`, `scenery` and `device_machine` tags with their model, collision and physics, under a Point that keeps all the tag's fields.
- **Halo Tag Editor:** dockable panel to edit every field of an object tag, show/hide or link its references, and write it with `Export Tag...`.
- **Shaders tab:** edits every field of the GlyphFX shaders (all types but `shader_transparent_chicago_extended`) with live viewport preview, `A Out`-`D Out` function sliders, `Loop to Timeline` and `Fit Timeline to Shader Animation`.
- **Animation Player:** plays the tag's animations on the model's bones and extracts the selected ones to JMA files.
- **Model Animations Importer** (`Import` > `Tag` > `Model Animations`): applies a `.model_animations` animation as keys on the scene bones.
- **Actor Variant Importer** (`Import` > `Tag` > `Actor Variant`): imports the character with its variant colors and its weapon in the hand.
- **Actor panel:** lists the unit states and AI impulses of each actor mode (`Asleep` to `Flaming`) with the animation the game plays, or what it does when it's missing; plays them with the game's weapon IK.
- **Create Object Tag** (`Tools` > `HCE`): creates an empty object tag Point to edit and export.
- **GlyphFX Animation Preview:** imported GlyphFX materials animate with the timeline, like in game (e.g. energy shields), and show the object's change colors.
- **GBXModel Importer:** imports Xbox `.model` tags; new options `Nodes`, `Markers`, `Geometry`, `Reuse Existing Nodes`, `Reuse Existing Markers` and `Node Prefix`.
- **Viewport labels:** names for object tag Points, bounding radius, markers and nodes (`Show Marker Names`, `Show Node Names`).

### Changed

- **Lua (LuaJIT):** all tags, JMS and JMA files are read and written with Lua; much faster imports and exports (e.g. 33k-vertex JMS export 10.4 s -> 1.9 s).
- **Undo:** imports and the JMS export run with undo off; `Ctrl+Z` no longer undoes an import.
- **invader-edit removed:** Camera Track export and Build Shaders use the toolkit's own tag writer; the `External Tools` settings were removed.
- **GlyphFX `shader_model`, `shader_model_extended` and `shader_environment`:** now an OSL map in a Standard material, so they no longer cover transparent shaders. Use `Rendering Level` `Advanced` in the viewport.
- **GlyphFX `shader_transparent_generic` and `shader_transparent_chicago`:** compile about 4x faster.
- **Menu:** `Import` split into `Tag` and `Source`.
- **Settings:** removed `Skip Uncompressed Vertices`.

### Fixed

- **GlyphFX materials:** `shader_transparent_generic` combiner outputs and stage color alpha, and `shader_model_extended` detail v-scales, were not imported.

## [5.8.0] - 2026-10-28

### Added

- **H5 Animation Tool:**
  - Converts Halo 5 `model_animation_graph` tags into JMA-family animations and applies them to the scene skeleton by node name.
  - Found under `Halo CE Toolkit` > `Tools` > `H5` > `H5 Animation Tool`.
  - Takes the rest pose from the `render_model` tags; `Auto Detect` finds the first person arms and weapon. `Build H5 Skeleton` creates the rig and `Check Scene Skeleton` compares the scene with it.
  - Graphs converted before are reloaded without decoding them again.
  - Retargets to the Halo CE first person arms (`Halo CE FP Arms Pistol` / `Rifle` presets) after `Capture Target Rest Pose`, with hand IK, `Shoulder reach` and optional camera motion removal. `Retarget All...` exports the whole graph.
  - The retarget keeps Halo 5's animated shoulders and lines up the middle knuckles, so the hands reach their targets (e.g. the magazine in reloads).
  - Runs on 3ds Max's bundled Python. Animation decoding is based on H5AnimExtractor by Generalkidd.

### Changed

- **Menu reorganization:**
  - `Tools` added `H5` submenu with `H5 Animation Tool`.

## [5.7.1] - 2026-10-28

### Added

- **Retargeting Tool:**
  - `Live preview` re-runs the scene retarget while per-bone `Adjust` angles change, to tune thumbs by eye.

### Fixed

- **JMA Importer:** importing an animation over a scene that already had one no longer leaves old keys behind, which caused bones to glitch on some frames during playback. The time slider now moves to frame 0 after importing.

## [5.7.0] - 2026-10-22

### Added

- **Node Renamer Tool:**
  - Batch-renames nodes in JMA-family and JMS files to follow Halo CE naming conventions.
  - Located in `Halo CE Toolkit > Tools > HCE > Node Renamer`.
  - Supports adding or replacing prefixes and finding/replacing text, with a preview before applying changes.
  - Exports to a separate folder (`converted` by default), preserving originals and other file data. Skips invalid, duplicate, empty, or over-31-character names and warns about inconsistent node lists.
- **Skin Bone Limiter Tool:**
  - Limits each vertex to a maximum of 2 bone influences, as required by Halo CE.
  - Located in `Halo CE Toolkit > Tools > HCE > Bone Weight Limiter`.
  - Supports hierarchy-based bone selection, transferring removed weights to the nearest retained bone, or keeping the two strongest influences and normalizing their weights.
  - Analyzes and selects affected vertices, logs sample weight changes, and optionally sets the Skin `Bone Affect Limit` to 2.
- **Packed UV Fixer Tool:**
  - Fixes UVs on Halo Campaign Evolved models using horizontally packed texture tiles, where U coordinates extend beyond `0..1`.
  - Located in `Halo CE Toolkit > Tools > CER > Packed UV Fixer`.
  - Scales U coordinates per material using texture dimensions, detected UV ranges, or a manual factor.
  - Updates the appropriate `Unwrap UVW` modifier or base mesh while preserving Skin modifiers.
  - `Analyze Selection` reports UV ranges, texture dimensions, and scaling factors. Materials already within `0..1` are skipped by default to prevent unnecessary changes on repeated runs.
- **Menu reorganization:**
  - `Tools` added `HCE`, `CER` submenus.
    - `HCE`: `Node Renamer`, `Bone Weight Limiter`
    - `CER`: `Packed UV Fixer`

## [5.6.0] - 2026-10-22

### Added

- **Retargeting Tool:**
  - Transfers animations between different skeletons, even when bone names, axes or rest poses differ.
  - Found under `Halo CE Toolkit` > `Tools` > `HCE` > `Retargeting`.
  - Both rigs only need to be in their bind pose to capture the rest pose; they don't need to look alike.
  - Bone mapping with `Auto Map` or by hand, with per-bone angle adjustments. `Swap` inverts source and target.
  - Keeps target bone lengths and copies animated translations. Optional hand IK (with shoulder reach) and camera motion removal.
  - Weapons follow the target hand if they're linked to it before capturing.
  - Retargets the scene animation or a folder of JMA-family files. `Halo CE file names` renames them to stock Halo CE names; animations without an equivalent go to `not_in_halo_ce`.
  - Mapping, adjustments and rest pose are saved as presets in `Documents\HCE Max Toolkit\retarget_presets`.

### Changed

- **Menu reorganization:**
  - `Build Shaders` moved to `Export` and renamed to `Shaders`.
  - `Tools` is now split by game: `HCE`, (I'll add more games in the future).
    - `HCE`: `Sphere to Helper Converter`, `Model Animations Extractor` (was `Extract Model Animations`), `Retargeting` and `Camera Track Builder` (was `Camera Track Generator`).

## [5.5.0] - 2026-10-01

### Added
- **Build Shaders Tool:**
  - New tool to create shader tags from GlyphFX materials.
    - Found under `Halo CE Toolkit` > `Tools` > `Build Shaders`
    - Reads every DirectX material of a Multi/Sub-Object material with `gfx` in its name (e.g. `cyborg gfx`).
    - The shader type comes from the material's `.fx` file, or from a FourCC tag in the material name (`armor #soso`). `shader_transparent_chicago_extended` needs `#scex`.
    - Bitmap references are taken from the texture paths (`D:\halo\data\test\bitmaps\a.png` -> `test\bitmaps\a`).
    - Tags are written with `invader-edit.exe`, which is not shipped with the toolkit.
- **Settings:** new `External Tools` group to set the path to `invader-edit.exe`.
- **shader_model_extended (`sose`, Ringworld):**
  - New tag definition, rebuilt from tag binaries: the full `shader_model` body followed by the extension (detail map 2, base/detail normal maps, specular color map and lighting, diffuse lighting flags).
  - `GBXModel Importer` and `Structure BSP Importer` build it with the GlyphFX `shader_model_extended.fx` effect.
  - `Build Shaders` creates `.shader_model_extended` tags from that effect (or `#sose` in the material name).

### Fixed
- **GlyphFX shader_model:** imported materials now also get the parent shader fields (radiosity/physics), `Use Xbox Channel Order` and the self-illumination animation period; `Build Shaders` writes the animation period too.

## [5.4.0] - 2026-09-18
### Added
- **Camera Track Generator Tool:**
  - New tool to generate camera points with a spline. 
    - Found under `Halo CE Toolkit` > `Tools` > `Camera Track Generator`

## [5.3.0] - 2026-07-21

### Changed

- Deleted all read shader modules to use the general tag parser.
- Refactored code for shader resolver.

### Added

- Compatibility plugin with **3ds Max 2027**.
- **GlyphFX**
  - Added in the settings window to choose instead 3ds Max stantard material.
  - Integration for `GBXModel Importer` and `Structure BSP Importer`.
    - Now the materials are automatically created with the original shaders type and tag data.

## [5.2.1] - 2026-04-15
### Changed

- **Model Animations Extractor Tool:**
  - Refactored code.
    - Removed `antr_reader.ms` as it's no longer needed after refactoring the struct mapping logic into `struct_mapper.ms` using the `parser.ms` instead.
- **JMA Exporter:**
  - Improved animation export reliability for rigs using helpers, IK, and similar setups.
  - Optimized the export process by removing unnecessary operations, resulting in faster exports.
- Unified the export logic to ensure both JMS/JMA exporters produce consistent results.

### Added

- **Model Animations Extractor Tool:**
  - Support for compressed animation data.
- **Read Utils:**
  - Short, long and float functions for little-endian.
- **Build Utils:**
  - Decompression for quaternion.
  - Interpolation functions for quaternion and vector3.
- **GlyphFX:**
  - Added `shader_transparent_chicago`, `shader_transparent_meter`, `shader_environment`, `shader_transparent_glass` and `shader_transparent_water` shader modules to the GlyphFX submodule for DirectX Shaders based on Halo CE's shaders

### Fixed

- **Model Collision Geometry Importer:**
  - Fixed an issue that could cause some collision tags to import incorrectly or fail to load.
  - Improved validation to catch invalid or corrupted tag data and provide clearer error messages instead of incomplete imports.
- **Parser:**
  - Improved how tag data is read, making imports more reliable across different tag layouts.
  - Maintained full compatibility with tags that were already importing correctly.
  - Improved diagnostics to make it easier to identify malformed tags or definition issues.
- **JMA Exporter:**
  - Fixed an issue where animations driven by helpers could export without movement.

## [5.2.0] - 2026-04-01

### Added

- **GlyphFX:**
  - New submodule for DirectX Shaders based on Halo CE's shaders.

### Changed

- **Coplanar Checker Utility:**
  - Moved files for better organization under `engine\utility_coplanar_checker.ms` and `engine\shaders\hlsl\coplanar_checker.fx`.
    - Updated `init.ms` to reflect new file paths.

## [5.1.0] - 2026-03-20

### Added

- **Settings Menu:**
  - New settings menu to configure various import/export options and global settings.
    - Found under `Halo CE Toolkit` > `Settings`
- **Coplanar Checker Utility:**
  - New utility for checking nearly coplanar geometry in models.
    - Found under `Command Panel` > `Utilities` > `Halo CE Toolkit` > `Check Coplanar Surfaces`
- **Structure BSP Importer:**
  - New importer for Halo CE Structure BSP (`.scenario_structure_bsp`) tags.
- **Parser:** 
  - `tagDataSkips` **mechanism** - detects `#tagData` (raw byte) fields in the main struct and records skip entries so the parser correctly seeks past inline rawdata between sibling reflexive blocks.
  - `skipBlocks` **parameter** - byte-skips entire reflexive blocks by name, avoiding wasted allocations for unused data.
  - `readOnlyBlocks` **parameter** - whitelist of blocks to fully parse; gap blocks before the last whitelisted entry are auto-skipped, everything after is dropped entirely.
  - `subBlockSkips` **parameter** - skips specific child blocks inside a given parent block, scoped only to that recursion level.

### Changed

- **Parser:** 
  - `readReflexiveBlocks` refactored from "batch all entries' paths then batch all rawdata" to a per-entry loop: reads tag-ref paths for entry N, skips rawdata for entry N, then moves to entry N+1. Matches the actual CE source format interleaving.
  - `tagDataSkips` is now threaded through `readParentBlock`, `readMainBlock`, `readTag`, and `readTagWithParents`. Existing importers remain backward-compatible.

### Fixed

- **Read Utils:** 
  - `shortB` / `longB` signed conversion - boundary check changed from `>` to `>=`, so the most-negative values (`0x8000` → `-32768`, `0x80000000` → `-2147483648`) now parse correctly.
- **Parser:** 
  - BSP crash at EOF - `clusterData` (8 bytes) and `soundPasData` (1 byte) inline rawdata in the `scenario_structure_bsp` main struct were not being skipped, causing byte-offset drift that corrupted all block reads from `clusterPortals` onward.
  - Garbage tag-ref paths with 2+ entries containing `#tagData` - the batch path/rawdata approach broke for multi-entry blocks (e.g., `materialsBlock` with multiple materials). The per-entry loop resolves corrupted paths for entries 2+.

## [5.0.3] - 2026-03-19
### Added
- **JMA Exporter:**
  - Added support for using helper objects (Editable Splines, Dummies, Points) to parent root nodes.
    - Useful for fixing incorrectly oriented animations without manually adjusting keyframes.
    - Recommended to use splines.
### Changed
- **JMA Exporter:**
  - Root bones parented to helpers now export correctly with the helper's rotation baked into the animation.

## [5.0.2] - 2026-03-19
### Changed
- **JMS Importer:**
- Added support for importing from the old single-line JMS format without requiring conversion.
  - The importer now automatically detects whether the JMS file is in the old single-line format or the new multi-line format and parses it accordingly.
  - This allows users to import older JMS files directly without needing to run them through the `JMS Format Converter` utility first.
- **JMS Format Converter:** 
  - Deprecated utility for converting old JMS format to new JMS format, as the importer now supports both formats natively.

## [5.0.1] - 2026-03-18
### Changed
- **JMA Importer:**
  - Now only imports animation data for visible nodes
    - Hidden nodes in the scene are silently skipped during import
    - Enables selective animation import by hiding bones you don't want to animate
    - Useful for workflows like importing only upper body animation while excluding leg movement
  - Optimized node lookup performance
    - Node visibility is now checked once at the start instead of on every frame
    - Restores fast import speeds for animations with many frames

## [5.0.0] - 2026-03-10
### Changed
- Replaced per-tag reader architecture with a new generic definition-driven parser based on `Gorilla` JSON definitions.
- Reorganized project structure.
- Replaced legacy logging calls with a new structured logging system supporting log levels (info, warning, error, debug, trace) and log file output configuration via `config.ini`.
- Export camera track tool was removed for now, it will be reimplemented in the next update.
- **Model Animations Extractor Tool:**
  - Use read functions in read_utils for better code reuse and maintainability.
  - Renamed constants for better readability and consistency.
### Added
- **GBX/Model Importer:**
  - Reuses existing markers in the scene. A dialog prompts you to confirm whether to reuse them.
- **Model Animations Extractor Tool:**
  - Extracts `.model_animations` tags to JMA-family source files (`.JMA`, `.JMO`, `.JMM`, etc.).
  - Supports overlay fixed animations.
- **Global** 
  - `config.ini` for logging and performance configuration.
    - Includes `skip_uncompressed_vertices` option (enabled by default).
- **JMS Importer:**
  - Reuse existing markers in scene. A dialog prompts you to confirm whether to reuse them.
- **Camera Track Exporter:**
  - Rewrite of camera track exporter.
    - Creates a camera track tag file.
- Generic tag writer for create tag files from MaxScript.
  - Includes a writing functinos for each tag data type (e.g., int16, int32, float, vector3d, etc.) and a generic function to write reflexive data blocks based on the Gorilla definitions.
  - Still need to test with more complex tags, only tested with camera track for now.
### Fixed
- **GBX/Model Importer:** 
  - Improved import performance with enable `skipping uncompressed vertices` (up to 68% faster).
  - **Path Utilities:** Fixed toolkit initialization failure in 3ds Max 2023 caused by incompatible `findString` syntax. The function now uses substring slicing instead of start position parameters, ensuring compatibility with 3ds Max 2023 and all newer versions. This resolves the "Argument count error" that prevented `config.ini` creation in the Documents folder.
  - **Import Scripts:** Fixed crash in gbxmodel, camera_track, collision, and physics importers when file path doesn't contain "tags\\" directory. The scripts now safely handle cases where `findString` returns `undefined`, falling back to displaying just the filename instead of causing an "Unable to convert: undefined to type: Integer" error in 3ds Max 2023.
  - Fixed path in macroscript for extract animation tool.
  - Added missing `readTagRefPath` function for reading shader references in gbxmodel importer.
- **GBX/Model Importer:**
  - Fixed reuse skeleton in scene.
  - UV coordinates importing incorrectly on models with negative V-space UVs
    - Importer was ignoring UV scale values stored in the model file (always using 1.0 instead of actual values)
    - UV flipping formula was inconsistent between compressed and uncompressed vertices, causing distortion

## [4.3.0] - 2026-02-15
### Added
- **JMA Importer:**
 - Add new tool to import source animation files. (Halo CE to Halo 4)
- **JMS Importer:**
  - Reuses existing skeleton nodes in the scene when importing multiple gbxmodels that share the same skeleton. A dialog prompts you to confirm whether to reuse them.
  - Skips marker creation if markers with the same name already exist in the scene.
- **Camera Track Importer:**
  - New rewrite tool for importing camera track tag files.
    - Creates a pyramid object for each control point with the correct position and orientation.
      - Assigns the pyramid objects to a `Camera Control Points` layer.
    - Creates a target camera with a distance of 70 and an FOV of 70, along with a dummy helper called `camera_track_dummy`. Assigns both to a `Camera Control Points Animation` layer.
      - Links the target camera to the dummy helper and creates an animation that matches the position and rotation of each pyramid object, with keyframes every 5 frames (starting at frame 0).
    - Viewport configuration: Sets the viewport to display the imported target camera in Viewport 3 (bottom-left) with default shading.

## [4.2.2] - 2026-02-11
### Fixed
- **Utils:**
  - Fixed normal vector decompression.
    - > Previous decompression method produced incorrect normal vectors, leading to visual artifacts in imported models.
- **GBX/Model Importer:**
  - Imported GBX models now load cleanly without auto-generated smoothing groups, preserving the original explicit normals from the file. This ensures the geometry appears exactly as intended.
  - Fixed issues with reading shader modules:
    - `shader_transparent_generic`
- **JMS Importer:**
  - Fixed explicit normal import.
    - Models containing explicit normals (without smoothing groups in extended metadata) now import cleanly, with no smoothing group data interfering with the normals.
- **Animation Importer:**
  - Add EOF check when reading the file to prevent read data that doesn't exist.
- **JMS Exporter:**
  - Fixed skin/vertex weights being lost on high-poly models when exporting with explicit normals (no smoothing groups).
  - Restructured geometry extraction to pre-cache skin data before `Edit_Normals` modifier access, preventing panel context corruption .
  - Fixed incorrect shading caused by improper smoothing group processing.
    - Exported models now match the original 3ds Max shading more accurately.
### Added
- **JMS Exporter:**
  - Support for exporting explicit normals.
    - Exporting with explicit normals takes approximately two-thirds longer compared to using smoothing groups.
    - Skips writing **extended metadata** when no smoothing groups are present.
- **JMS Importer:**
  - Support for models that combine smoothing groups and explicit normals (one method per region).
    - The importer automatically detects which method is used in each region and applies the appropriate normal/SG data, ensuring optimal visual fidelity.
    - As a best practice, use only one method per region in your workflow.
      - > If both methods are combined within the same region, **explicit normals will be discarded**.
- **GBX/Model Importer:**
  - Reuses existing skeleton nodes in the scene when importing multiple gbxmodels that share the same skeleton. A dialog prompts you to confirm whether to reuse them.
  - Skips marker creation if markers with the same name already exist in the scene.

## [4.2.1] - 2026-02-02
### Changed
- **JMS Importer:**
  - Added smoothing group import: 
    - Reads smoothing groups from extended metadata section
  - Removed Shader/bitmap paths section in extended metadata no longer read (obsolete format) and now uses the field below shader name to write the bitmap path.
  - Support for modern JMS format:
    - JMS files exported from fbx-to-jms tool and Blender toolset.
      - Skeleton hierarchy now builds correctly.
    - > _Too old JMS files are not supported anymore. Use the `JMS Format Converter` utility to update them._
### Fixed
- Support for 3ds Max 2024.
- **JMS Exporter:**
  - Performance Issues: Improved vertex welding performance by 70%
    - Exporter was significantly slower on large models due to inefficient string handling and redundant hash computations.
    - Export time reduced from 26+ seconds to ~10 seconds for large models (82K vertices, 59K triangles).
- **Model Collision Geometry Importer:**
  - Add symbols to material names if the geometry has flags such as  `% = two-side` `* = two-side/invisible` `^ = climbable` `- = breakable`
  - Prevent import duplicated geometry on surfaces with the `two_side` flag.
- **JMS Importer:**
  - Fixed the smoothing group mapping to correctly apply to each region's faces, regardless of how the geometry is organized in the file.
    - Smoothing groups now import correctly and are properly preserved across all regions.
### Added
- **JMS Exporter:**
  - Vertex welding: 
    - Vertices are now properly deduplicated, reducing vertex count by ~57% (e.g., 2589 vs 6048 vertices with `cyborg` model).
  - Added smoothing group export: 
    - Smoothing groups now written after triangle data in extended metadata section.
  - Improved normal handling: 
    - Auto-detects smoothing groups and falls back to face normals when absent.
  - File size: ~57% smaller with proper vertex sharing.
- **JMS Format Converter:**
  - New tool to convert old JMS format (single-line) to new JMS format (multi-line) for compatibility.

## [4.2.0] - 2026-01-31
### Added
- **JMS Importer**
  - Add new tool to import JMS files.
  - Check all the features [**Here**](https://github.com/markmcfuzz/HaloCE-Max-Toolkit/wiki/Import-Tools#jms-importer)
- **JMS Exporter:**
  - Support extended metadata check details [**Here**](https://github.com/markmcfuzz/HaloCE-Max-Toolkit/wiki/Export-Tools#6-export-extended-metadata)
- **Utils:**
  - New general functions for read and write extended metadata in jms files.
### Fixed
- **GBX/Model Importer**
  - Issues with reading shader modules:
    - `shader_model`
    - `shader_transparent_glass`

## [4.1.0] - 2026-01-29
### Added
- **GBX/Model Importer:**
  - Support for read more shader types.
    - > _(before only `shader_model` were supported)._
    - New supported shaders:
      - `shader_transparent_chicago`
      - `shader_transparent_chicago_extended`
      - `shader_transparent_generic`
      - `shader_transparent_glass`
      - `shader_transparent_meter`
      - `shader_transparent_water`
  - Basic material configuration in 3ds Max for transparent shaders. 
    - > _(In the future, I plan to recreate the Halo CE shaders in 3ds Max as much as possible.)_
  - Support for `.bmp`, `.tga` and `.dds` texture formats in addition to existing `.tif` and `.png` support.

## [4.0.1] - 2026-01-25
### Fixed
- **Shader Model:**
  - Reading shader model empty paths. (This fix some cases with the gbxmodel importer where the `shader_model` tag has empty texture paths that caused the textures `tif/png` never import correctly even if the files exist in the correct path in data folder).
### Added
- **Gbx/Model Importer:**
  - Support for containers/helpers in the node hierarchy for organize several objects. This was a petition from a user.
    - Usage: Create a container with the symbol `/` as prefix name (e.g., `/my_container`) and link objects to it, (geometrys, markers etc).

## [4.0.0] - 2025-12-15
### Changed
- Major Refactor:
  - Complete migration of the distribution system:
  - The **`.mzp`** format used in previous versions has been abandoned.
  - The project is now distributed as an **Application Package** with an `.exe` installer.
  - Files are automatically installed in `AppData\Roaming\Autodesk\ApplicationPlugins`.
- Users with earlier versions (≤3.7.0) must manually uninstall the `.mzp` file before installing the new version.
  - Starting with this version, all updates will be made via the **plugin package** system.

### Fixed
- Max version detection to maintain support in 2023-2026.
  - Previous versions to 2023 may not work, depending on the MaxScript API changes. Reporting issues is appreciated.

## [3.7.0] - 2025-12-12

### Added
- **Animation Exporter:** New implemented exporter for Halo CE Animation files.
  - Support for node keyinfo:
    - **Geomobject:**
      - `Standard Primitives`
      - `Extended Primitives`
    - **Helpers:** 
      - `Bone`
      - `CAT Object`
      - `Biped Object`
- **Object Builder (global functions):**
  - Introduced a **helper-based marker system**
    - Startup script to add the helpers in the create panel.
    - Find it under `Create` > `Helpers` > `Halo CE` > [`HCE Marker` | `HCE Physics`]
    - Customizable **radius** (1:1 with Halo CE), and **color**.
    - **Name text box:** write the marker name and press enter to add the prefix. (e.g., `marker_01 + enter key` > `#marker_01`, `masspoint_01 + enter key` > `+masspoint_01`)
- **JMS Exporter:** 
  - Support export for: 
    - `CAT Object`
    - `Marker Helper-based`
      - _Markers based on spheres are still supported._
- **GBX/Model Importer | Collision Importer:**
  - Support creation for:
    - `Marker Helper-based`
      - _Markers based on spheres are deprecated._
- **Sphere to Helper Conversion Tool:** 
  - New utility to convert existing sphere marker objects to marker helpers.
    - Found under `Halo CE Toolkit` > `Tools` > `Sphere to Helper Converter`
    - Preserves position, scale, and custom properties.
    - Assign the helpers in a `Markers` layer
### Fixed
- **Physics Importer:** Update collect nodes in the scene from a global function in utils that add more prefix node names.
- **GBX/Model Importer:** Global function in utils to check prefix node names and converting to bones.
- **JMS Exporter:** Validation for exclude markers that are physics/pathfinding (`+`) and must be parent in a node with a geometry on it.
### Changed
- **Utils:** 
  - Moved common file writing functions for reuse across exporters.
  - Check if an object is a marker (names starting with `#` or `+`).
  - Check if an object is a physics marker (names starting with `+` just for an exclusion).

## [3.6.3] - 2025-12-08

### Fixed
- **JMS Exporter:** Support for biped object.

### Changed
- **GBX/Model Importer:** Smoothing groups set to 1 for all faces. There is no reliable solution to restore the smoothing groups in an accurate way.

## [3.6.2] - 2025-12-08

### Fixed
- **JMS Exporter:** Region `__unnamed` was created even when all objects were assigned to a selection set (`region`).

## [3.6.1] - 2025-12-07

### Fixed
- **JMS Exporter:**
  - Incorrect rotation when exporting skinned editable mesh/poly.
  - Incorrect position when exporting editable mesh linked to a root node.
- **GBX/Model | Collision Importer:**
  - Prevents `Named Selection Sets` from being overwritten when importing multiple models with the same region names.
    - Now when you import a model, it checks if a selection set with that region name already exists, and if it does, it adds the new objects to it instead of replacing the entire set and losing the previously imported objects.

## [3.6.0] - 2025-12-06

### Added
- **JMS Exporter:** Complete rewrite from scratch with significant performance and stability improvements.
  - **8× faster** on typical models (e.g., cyborg model with all LODs: **1.1 s** vs **8.92 s**).
  - **3.3× faster** on large models (e.g., 60K-polygon models: **~15 s** vs **50 s**).
  - Optimized file writing with batched output.
  - Improved memory management for complex scenes.
  - More accurate normal calculation using smoothing groups.
  - Skin weight data is now pre-cached for faster processing and more reliable bone assignments.
  - **New regions workflow:**
    - Supports `Named Selection Sets` for region assignment.
    - Face-based region selection remains fully compatible.
  - Exporting directly from `Editable Poly` is now supported. No need to convert to `Editable Mesh`, even for collision geometry and structure bsp open-edge errors will no longer appear.
- **GBX/Model Importer:** Support for Named Selection Sets based on region names for automatized region when importing models.

### Fixed
- **GBX/Model Importer:** Bone orientation by applying quaternion directly in node hierarchy linking.

## [3.5.1] - 2025-12-02

### Fixed
- **Physics Importer:** Attributes panel wasn't displaying the mass and density values correctly.
- **Model Collision Geometry Importer:** Crash when importing collision geometry with empty BSP data.
- **GBX/Model Importer:** 
  - Enhanced vertex format support with automatic validation for Halo Custom Edition and MCC files. Intelligently compares formats to select the most reliable data for optimal performance and accuracy.
  - Implemented local node indices remapping for correct vertex skinning with part-specific bone assignments.
  - Fixed UV coordinate format error preventing texture mapping (Point2 to Point3 conversion).

### Changed
- **Model Collision Geometry Importer:** Collision geometry now can be imported without requiring a pre-existing node hierarchy.
  - When no hierarchy is found, a new node named `frame root` is automatically created, and all imported geometry is attached to it.
  - This workflow is primarily intended for single-node collision setups or missing gbxmodel.
- **GBX/Model Importer:** Create bones for all nodes, spheres are disabled for now.

## [3.5.0] - 2025-11-25

### Added
- New implemented tag reader for **Shader Model** tags.
- **GBX/Model Importer:** Added support for automatic texture application to materials on imported geometries.
- Decompress functions to utils.ms for handling compressed vertex data.
- **Physics Importer:** Assigned mass point spheres to a `Physics` layer.
- **Model Collision Geometry Importer:** Assigned geometries to a `Collision Model` layer.

### Fixed
- **Utils:** Fixed issue where the reflexiveData struct was not being properly instantiated, leading to errors when reading reflexive data.
- **Model Collision Geometry Importer:** Lost permutation names on imported collision geometries.
- Increased speed of various file reading and build operations across gbx,collision and physics importers.

### Changed
- GBX/Model, Model Collision Geometry and Physics Importer code refactor bases on structs for better readability and maintainability.
- Silence import success/failure message boxes in physics/collision importer to reduce interruptions.

## [3.1.0] - 2025-11-16
### Added
- **Physics Importer:** Clears the MaxScript listener before and after import for better visibility of messages.
- **Physics Importer:** Garbage Collection before loading modules to clear old structs from memory.
- New config.ms module for globals settings.
- Implemented logger instead "format" for better message handling.
- **Model Collision Geometry Importer:** Named selections for objects based on their region names.

### Fixed
- **GBX/Model Importer:** Optimized file reading for increased import speed.
- **GBX/Model Importer:** Duplicated geometries with models containing one LOD only.
- **GBX/Model Importer:** Asign the objects to the correct layers based on their type. (e.g., "Physics", "Geometry Model", "Nodes").
- **GBX/Model Importer:** Multi-region models missing triangles due to incorrect vertex `index 0` handling during triangle strip conversion.

### Changed
- **global_functions:** Renamed read_utils.ms to utils.ms and tag_classes.ms to tag_metadata.ms
- **Utils:** Move general utilities in a global struct for better organization.

## [3.0.0] - 2025-11-13
### Added
- **GBX/Model Importer:** New implemented importer for Halo CE GBX/Model files.
- **Model Collision Geometry Importer:** New implemented importer for Halo CE Model Collision Geometry.
- Utility module for general functions and tag metadata.

### Changed
- Phyton modules were removed and all functionality was ported to MaxScript.
- Modularized MaxScript codebase for better organization and maintainability.
- **Physics Importer:** Various improvements and refactoring for better performance and maintainability.

## [2.2.0] - 2025-11-12
### Added
- **Physics Importer:** Automatic Node Linking - Links mass points to `frame`, `b_`, and `bip01` nodes if existing in the scene.
- **Physics Importer:** Orientation - Uses forward/up vectors from physics data for proper mass points rotation.
- **Physics Importer:** Custom Attributes Panel - Complete mass point data display in Modify panel including name, node index, linked node, powered mass point reference, mass/density values, and friction properties.
- **Physics Importer:** Color-Coded Spheres - Visual distinction by friction type (Orange=Point, Cyan=Forward, Magenta=Left, Green=Up, Yellow=Unknown).
- **JMS Exporter:** Converts Editable Poly objects to Editable Mesh for export and restores them afterward with it's modifiers (only skin info supported).

### Fixed
- **Physics Importer:** Binary Reading - Enhanced physics tag parsing with proper mass point structure handling.

## [2.1.0] - 2025-11-11
### Fixed
- **Collision Importer:** Function loading timing issue causing "undefined" errors on fresh 3ds Max sessions.
- **Collision Importer:** False error reporting where successful imports incorrectly triggered fallback methods.
- **Collision Importer:** Temporary file cleanup now works in both success and failure scenarios.
- **Collision Importer:** Enhanced error logging and status messages for better troubleshooting.
- **Collision Importer:** Added mechanism for MaxScript function loading (5 attempts with delays)

## [2.0.0] - 2025-11-11
### Added
- Collision Geometry Importer
- Physics Importer
### Fixed
- Warnings and errors on JMS / JMA exporters

## [1.0.0] - 2025-09-24
### Added
- Initial release
