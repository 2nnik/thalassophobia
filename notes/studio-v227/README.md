# Drift Bell and ascent balance • unpublished Team Create v227

Place 133428803360145. Eight complete live scripts compared with Studio on 16 December 2026. DiveSalvage is a new ModuleScript under ServerScriptService. No asset import, published configuration or new remote required. Some local server and client copies predate Studio changes. Use this snapshot for cross-checks.

## Play

Drift Bell enters the incident queue from 3800–4150 m and expires if still busy beyond 5650 m. It needs ten quiet seconds. Descent pauses for 72–77 s or until recovery. Two shared power cores sit on either side of the bell off starboard. One diver can recover both, two can split up. A successful Return after collecting both and all surviving divers coming aboard gives up to 8 battery. Timeout costs up to 5 hull, releases the event and restarts normal progression. All existing drive controls still work.

A diver gets a survey laser on deployment if missing. Each diver draws one ribbon ray. Its three points regenerate after retreat. One hit pushes it back, three cause an 8 s retreat. One touch costs up to 12 HP and the ray backs off for five seconds. A crewmate inside can pulse both away from the Dive Lock panel beside the Crew Mess door. Seven seconds of cover, 14 s cooldown. The guide entry unlocks on an actual encounter or successful cover pulse.

Reboarding the artifact gives 15 s of launch protection and 42 s before another recurring roll. The Pursuer cannot gain during a quiet angler pass and for eight seconds afterward. The pulse station diverts an active angler, dislodges a squid or pushes a closing Pursuer back and holds it for seven seconds, in that priority order. Ascent recharge is 32 s. No new propulsion faults on ascent. The threat scheduler queues first sightings when occupied and gives repeat threats separate cooldowns. It avoids rolling another attack over exposed divers, a busy cabin, parasites or an existing encounter. Seabed and ascent no longer roll new limpet latches. Eggs already implanted still progress. Hard and Nightmare keep physical cues.

## QA

Single-client Studio Play with forced early event, depth and position jumps. Confirmed real airlock prompts, two core prompts, automatic tool issue, normal tool activation through three hits, retreat, contact unlock, return, battery reward and continuing descent. On an actual artifact return the pulse reduced the closing Pursuer meter from .225 to .035. Removed all test overrides. Pre-existing asset type warning 203785492 persists.

19 local Lune test files passed. The old Nightmare test explicitly required stacking so its expectation was revised and recovery verified. Studio checks below exercise live sources with temporary unattached models or synthetic state. Two diver proxies plus a ship operator verified support, proximity, disconnect, banking, pulse response and cleanup. 32 high-pressure angler passes with no turret, 16 cooldown scenarios. 160 synthetic descents and 160 scripted ascents with prompt defenses and simulated repairs across four difficulties. All 160 ascents completed over 314 angler passes. These checks establish available counterplay only. Full-duration human testing, mobile and real simultaneous clients remain open. No publication.
