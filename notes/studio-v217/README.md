# Studio v217 • Kestrel presentation and crew guidance

Unpublished Team Create save for place 133428803360145, based on the opened v212 place. This folder contains the seven full, current Edit sources touched in this pass. Use Studio as the source of truth. Do not overwrite newer changes with the older local mirror. Explorer folders correspond to ServerScriptService and StarterPlayer.StarterPlayerScripts.

- New DiveDockFinish (server Script) adds the bunker briefing miniature, aisle and lighting at runtime. It does not change cell logic. The authored Workspace.Thalassa.LobbySpawn moved from (0, 153, 696) to (0, 153, 683) for camera clearance. DiveWorld copies this marker to the physical spawn.
- New DiveSeascape (client ModuleScript) attaches visual water layers to ShipEnvelope. Only two imported panes change locally to render transparent effects. Resets on results. Camera, exterior, surface and Bloom bypass the water layers.
- New DivePassage (client ModuleScript) contains the current route, role guidance and recovery advice. DiveClientGuide now shows a single hideable order and marks drive headers. DiveClientInstruments calls the water module and keeps fake scares separate from real contact calls. DiveClientTerminal draws the recorder report.
- DiveController adds crewCarrying, pairedRepair, braceHeld and bracing to snapshots and duration plus lastDepth to results. No new remotes. No changes to damage, payout, timing, respawn limits or crew eligibility. The shipped source here includes the newer live-only dependencies and respawn logic.
- Verified in solo Play with depth jumps, prompt inputs, actual artifact pickup, an actual Pursuer timeout and results cleanup. Offline 17 test files passed. Repair role UI used simulated states. No live multiplayer or mobile test. Studio logged an existing asset type mismatch for 203785492 and disabled API access for Cmdr. No game publication or main branch update.

Keep the music, creature art, boarding and respawn systems already in Studio. No outstanding file reservations from this pass.
