# Thalassa Studio handoff

Place **133428803360145**, experience **10777975725**. Latest verified unpublished save **v195**, December 12, 2026. Open the latest Studio place or use Version History for the complete place versions. This directory contains 26 full live script sources for the work below. Folder paths mirror Explorer, and file suffixes identify script types. It is a review snapshot, separate from the active game source and Studio-only geometry.

| Studio save | Changes included |
| --- | --- |
| v177 | Two independent EVA lifelines. A stalled thruster uses a bracer at the working nozzle and timed circles at the failed nozzle. One diver can finish when a second is unavailable. Releasing the brace cancels calibration while both divers are available. Repairs finish with propulsion off until crew restart it. |
| v180 | Clean Studio save after removing the two temporary co-op fixture hooks. Solo Play exercised a naturally occurring stall past 1,600 m, all seven timing inputs, the airlock return and manual drive restart. |
| v183 | Directional squid and Fangtooth Shoal cues; original ranges with brighter hand/suit lamps; compact systems HUD and fine grain; laser discharge and colored impacts; axe swing and contact audio; reduced idle/engine battery drain. |
| v185 | Rebuilt cylindrical Survey laser, subtle peripheral grain, and grounded sprint-only footfall camera motion with Reduce Motion support. |
| v187 | Restore the base camera before stock camera update so sprint motion cannot accumulate pitch. Bleeding darkens the edges and increases blur as HP drops. Low HP alone produces a red vignette with no injury blur. |
| v190 | Two-handed R15 Survey laser pose follows the reticle and replicates aim and recoil. Server validates hits. Client traces begin at the rendered muzzle. |
| v192 | Two-handed axe animation, pressure-dressing wrap, and healthy-recipient feedback. Dressings keep the +55 HP ceiling and stop bleeding. Above 90% HP without bleeding, a dressing stays in inventory. Added the private guide and persistent encounter files gated by actual in-run events. |
| v195 | Rebuilt the axe with a ribbed haft, forged cheek, beveled edge and rear pry hook. The edge points down the aisle during the ready pose. The bridge's existing Trench Profile now opens the restyled guide with E. A replicated 3D trench projection appears while anyone reads it. The world projector and private menu have separate startup and click cues. The local guide camera follows the chart as the ship descends. |

## Integration

- The bridge chart remains named Illuminated chart surface. DiveGuideStation locates it through Chart depth readout, attaches the E prompt, and builds the projected contours as welded, non-colliding parts. The crew-mess PC was runtime geometry and has been removed from the installer.
- DiveController privately sends FieldGuide with the chart and a reader-session ID. CloseFieldGuide validates that session and closes the projection only after the last reader leaves. The player profile still owns contact discovery.
- DiveMedical builds both the displayed and held axe, and still owns timed strikes and medical effects. DiveFieldToolMotion and DiveLaserPose pose the hands locally for equipped gear.
- Studio version history is authoritative for the complete place, including geometry, templates, and live-only integrations. Compare a script against the live project before editing; this mailbox snapshot does not deploy or overwrite Studio.

## Verification

Single-client Studio v195 verified the real E prompt, visible 3D projection, private tabs, ten locked silhouettes on a clean profile, all three loaded audio cues, and Q closing the menu and projection. The camera followed over 7 studs of ship travel with zero measured relative drift. A server fixture verified the projection stays up for the second reader and ignores a stale close ID. The axe was picked up from the actual locker; its measured horizontal facing dot was 0.98 and the swing returned to its ready pose. All 16 offline Luau suites passed. The previous v192 tests verified the 500 m angler dossier reveal and bandage refusal/cancellation/bleeding cases. A full live two-client session and live profile persistence were not exercised. Local multi-client Studio previously stalled this workstation.
