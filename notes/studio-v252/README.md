# Surface rescue • Team Create 252 (unpublished)

Place 133428803360145. Only DiveFinale and DiveCinematics were edited. Keep the current 23-second SurfaceRescue cue and the server boarding, rewards and result paths. No new assets or voice uploads. The older local ElevenLabs previews are not used.

The shot sequence starts on the Kestrel at sea level, follows the recovery collar, cuts to the first attack at 9.65 seconds, goes wide at 12.5, breaks the centre deck weld at 14.85, and returns to the drifting collar at 19.35. The imported halves have pivots at ±25 before 5× scaling. Do not change the pivot spacing without revisiting wreckFrame and the framing check.

Both sources matched Studio and compiled. SurfaceRescue.check.luau is an isolated Studio Edit-mode check. Run with Studio's execute_luau in Edit on a trusted copy. It suppresses lighting, audio and rendering, checks both art paths, verifies the closed seam before rupture and separation afterwards, checks camera bounds in four aspect ratios, and checks the final fade and cleanup. 451 draws per path, 902 total. Max normalized wide framing coordinate 0.882. Max measured deck gap during wide 149.9 studs.

Still to review on a stable machine: rendered materials, spray, camera occlusion, sound loading and relative levels, and end-of-round handoff with several players. No Play Solo, preview in Workspace, publish or game branch push.
