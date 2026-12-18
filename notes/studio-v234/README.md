# Thalassa • Studio v234

Unpublished Team Create draft for place 133428803360145, based on v233. These are the eight complete changed scripts. Keep the v233 changes, including DiveReserve. DiveClosePass is a new ModuleScript in StarterPlayerScripts required by DiveClientFeedback. DiveController is the existing server Script. Use the rest as ModuleScripts at the indicated paths.

## What to look for

After cutting propulsion for an angler, stay silent until the flank finishes passing the windows and the chime plays. Port first, then starboard. A new close-up runs locally against HullMotion. It cannot cause damage or block raycasts. Normal rules for a premature restart are unchanged.

At FD-09 the second core wakes a six-jawed siphon. Return all divers before the jaws close to get up to 12 battery. The bonus window is 14/11/10/9 seconds on Easy/Normal/Hard/Nightmare. The onboard pulse array recharges for a single four-second extension, even if just used on rays. The jaws take the bell and clear the rays. Players can still earn up to 8 battery through the normal return deadline. On a last-second second core the base timer extends to give at least six seconds beyond the bite. The event itself never forces a player death. Old full timeout cost is unchanged. Keep the hatch accessible during the entire return.

Major events, scripted threats and ambient rolls now share a recovery check. A completed threat gives 10 seconds before another rolls, with longer protections preserved. EVA status is checked before starting a cabin encounter. Avoid consecutive random repeats. Both guides now cover the changes.

## Tests

22 local Lune suites passed. Three updated or new ones included. Run from thalassa-live with the scripts under src/. The seeded test runs 32 synthetic descents with cooperative responses and separately checks controller arbitration with mocked directors. It does not simulate character physics, latency, all cabin events or infection. Studio Edit checks under edit/ simulate two divers and an operator, test outcomes and manually advance the visual effects against an isolated ship. No Play session, actual multiplayer, audio mix or mobile test due to prior PC crashes. Remaining QA includes visibility through real hull windows, clarity of the clear chime, clean escape timer feel and performance on mobile.
