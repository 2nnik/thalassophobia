# Thalassa • Studio 229

Unpublished Team Create save for place 133428803360145. These are the six full script sources read back from the saved work, including changes on top of v227. The only new module is ServerScriptService/DiveCabinArt. Preserve unrelated scripts, assets and newer work. The two mapping additions to studio-place.json are DiveCabinArt and the previously Studio-only DiveFish, both ModuleScripts.

## Lighting properties in Studio

LightingStyle Realistic, PrioritizeLightingQuality false, ShadowSoftness 0.40, EnvironmentSpecularScale 0.39. The default duplicate BloomEffect (Intensity 1, Size 24, Threshold 2) is disabled. The authored one (0.23, 18, 1.4) and the independent jellyfish effect remain. No input or combat changes.

## Visual pass

- DiveArtPass invokes DiveCabinArt once before hull welding and work lamp registration. Numbered bulkheads, pressure collar, bunks, locker decals and mess print. Eight diffuse fill lights in place of eight point lights at the doorway markers. All new cabin lights follow DiveWorld for alarms, power loss, contact flicker and depth.
- DiveDockFinish adds intake arches, numbered lanes, threshold lights and textured tread. Cell lights retain their status colours.
- The old dock box's Pelagic scattering SurfaceGuis now mirror their host transparency. The previous box was visible outside even with hidden walls. DiveSeascape keeps shafts and drifting life on EVA and removes the flat backdrop there. CCTV, searchlight, Bloom and surface keep control of their own scenes. DiveFish changes the silhouettes. DiveClientInstruments keeps grain and water tint in a separate full-viewport layer under the HUD.

## Verification

Solo Play before the interruption covered the lobby, bridge, mess and EVA. Tested softer cabin light on the running client. After a reported PC crash no further Play session was started. Checked full sources and compilation in Edit, plus isolated cabin and lobby construction, screen-layer visibility and water state transitions with the attached checks. All 19 local suites passed. Final brightness, poster, sign angles, full-screen coverage and low-end/mobile performance need visual review. No live multiplayer run. Prior asset warning 203785492 observed. Do not run multiple clients on this PC.
