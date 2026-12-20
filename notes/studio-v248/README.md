# Thalassa group event controls

Studio place 133428803360145, Team Create version 248, unpublished. The eight modified scripts and the unchanged DiveCmdrClient are included here in full. Keep the existing Studio Cmdr library and DiveCmdr.Commands children with setdepth. Edit script sources in place.

During a dive, after waking and starting propulsion, use P, D-pad right, or COMMANDS (hold Left Alt to use the mouse in first person). Pick a tab and an encounter, then press START to affect the current crew. Use X, P or gamepad B to close. The panel is restricted to rank 254+ in the owning group even in Studio. F2 keeps its previous Studio access.

- Voyage covers Jellyfish Bloom, Drift Bell, Pressure surge, Ballast rupture, Stillwater and The Knockback. Turn sonar on for The Knockback.
- Ship covers Cabin blackout, Knocking bunk, Drive overheat, Thruster stall, Window crack and Hull breach.
- Creatures covers Leviathan angler, Giant squid, Hull crawler, Barnacle colony, Fangtooth shoal and The Hollow.

The server accepts one named encounter from a living crew member aboard the current dive. Requests are rate limited. Start with all living divers aboard, engine running, after intake, while clear of active contacts and major repairs. Manual starts can precede usual depth unlocks. Commands stop at 9,450 m on descent. The only ascent option is an unused Bloom starting at 6,210 m or deeper with enough chase distance. Bloom and Bell are once per dive.

## Verification

All eight changed scripts matched Studio readback. 71 scripts compiled and 31 Lune checks passed in the review copy. The new tests cover the 18 dispatch paths with one and two simulated crew, round changes, access checks, remote dispatch, menu controls and guest snapshot exclusion. Group responses, UI, players and cabin geometry are simulated. No live playtest was launched due to repeated PC freezes.

Before release, check a real group admin and a non-admin in one crew. Verify first-person cursor release, touch/controller input, the shared encounter effects, rejection while another event is active and normal controls on close. Keep new edits on top of current Team Create sources.
