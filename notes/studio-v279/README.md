# Thalassa · Last Breath

Place 133428803360145, unpublished Team Create save 279. The studio folder is the full source read back from the open place. DiveWorld in thalassa-live keeps the pre-existing local differences. The before folder holds the previous Studio scripts.

## Contents

- StarterPlayerScripts has DiveLastBreath and DiveMotionCurves, both ModuleScripts. The curves are seven Blender tracks sampled at 24 fps with continuous interpolation. There are no separately published animation IDs.
- Existing DiveDeathClient and DiveWipeClient remain LocalScripts. They retain respawns, results cards, sounds and the crew feed. DiveCinematics owns the camera and DiveFinale supplies the pull-down. The win cutscene is unchanged.
- ServerScriptService.DiveWorld drives the existing squid, angler and crawler joints, plus the moving pursuer. No change to the simulation, damage, unlocks, rescue windows or remotes.
- ReplicatedStorage.Kestrel Last Breath is the group package 92749003087806. It contains seven MeshParts. In this place they are anchored, non-colliding, at 1 / 0.28 scale and colored to match the Blender palette. Size is about 10.23 × 8.01 × 5.21 studs. No image textures. Do not reset the customized package or replace it from the catalog without restoring scale and colors.
- ReplicatedStorage.DiveStuntDoubles holds the visible meshes from workspace.Thalassa.Contacts.Leviathan, GiantSquid and the Kestrel exterior. No gameplay constraints. BuildDoubles is the one-time builder if the folder is absent. The scene clones these locally so streaming out an actor cannot cancel its shot.

## Checks

Isolated Edit-mode samples only. The checks directory captures the harness used with temporary copies in ServerStorage.KestrelMotionReview274. The harness uses a stand-in camera, controlled elapsed time and reduced test geometry. No live test objects were left in Studio.

For a low-load client review, check the squid tear from the bridge and from the engine, swim during the reveal, then watch the hands at the beak. Check a flood from the airlock, angler cut to the intact boat, WormGrab → WormRescue, WormGrab → WormDeath and Pursuer. Check revive during a death card with and without Reduce Motion. Watch for the camera returning cleanly. Mobile framing, multiplayer timing and final mix still need testing.
