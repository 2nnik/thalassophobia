local Manual={}

Manual.sections={
	{"Mission",{
		{"Deploy from the holding cells","Enter a holding cell. Its owner sets crew size, difficulty, privacy and invites, then launches. A crew of one starts a solo dive."},
		{"Build your loadout","Open TRAITS in the bunker. Your first trait is free and equips immediately. Each later spin costs 25 earned credits and always unlocks a new trait."},
		{"Plan with your crew","Check cell loadouts in TRAITS. Equip one trait each. Crew bonuses count once. Pair Field medic for two extra dressings with Pulse relay for faster ascent pulses."},
		{"Respawns","Easy has unlimited respawns, Normal has three, Hard has one and Nightmare has none. Losing the ship ends the dive for everyone."},
		{"Career orders","Open CAREER in the bunker. Every base credit earns 1 XP. Complete the order for 50 XP and 25 extra credits. Orders rotate after dives reaching 1,000 m."},
		{"Emergency abilities","Equip one ability alongside your trait. It activates once per dive, even if you respawn. Matching ship abilities share one use. Last Breath is free."},
		{"Reserve Berth","This optional permanent pass adds one personal respawn on Normal and Hard each dive, starting at launch. It cannot save a lost ship."},
		{"Start the descent","Wake aboard the Kestrel and start propulsion in the Drive Hall. The full descent to 10,000 m takes about 15 minutes with the engine running. Watch your depth, hull and battery."},
		{"Recover the artifact","At 10,000 m, leave through the starboard airlock. Follow the gold lines and open all three seals. Swim up when the seabed turns red. Taking the artifact starts the chase. Return through the outer latch and keep propulsion running."},
		{"Surface and board","The ascent takes about seven minutes at full thrust. At the surface, follow the boarding instructions and exit through the airlock."},
	}},
	{"Systems",{
		{"Movement","Hold Shift or press the controller's left stick to sprint. On touch, use RUN. Releasing sprint lets stamina recover."},
		{"Bridge instruments","Sonar sweeps chart contacts and hull growth using battery. Use the CCTV desk for exterior feeds. The searchlight has its own map. Pick a bearing to direct the beam."},
		{"Leaks and power","Hold to seal a cracked window. A major breach needs a plank and a timing repair. Hull welder gives 25% more timing tolerance for patches and thruster calibration. See Events for emergency procedures."},
		{"Airlock and lifelines","Two divers can leave together. Check your oxygen and tether range before swimming off. Look where you want to swim, follow the on-screen controls, and use the outside latch to board."},
		{"Pulse array","In the Dive Lock, use the lit console beside the Crew Mess door. It covers divers every 14 seconds during salvage. On ascent it can divert an angler, release a squid or slow a closing Pursuer. Recharge on ascent takes 32 seconds, or 24 with Pulse relay."},
		{"Silent ascent","You can still stop propulsion when the angler approaches. The Pursuer cannot gain ground during that pass or for eight seconds after it clears. Restart promptly. Other engine shutdowns still let it close."},
		{"Cabin lighting","Use the breaker by the accumulators to cut the cabin lights. Press F for your handheld light. Outside, the suit lamp gives you a short view ahead."},
		{"Difficulty","Higher difficulties forgive fewer impacts and offer fewer respawns. On Hard and Nightmare, listen to the hull and watch the instruments for danger. On Nightmare a direct predator strike can end the run."},
	}},
	{"Equipment",{
		{"Pressure dressing","Pick one up from the emergency locker. Use it on a nearby crewmate you are aiming at or on yourself. It restores up to 55 HP and stops bleeding. Save it if the patient is above 90% HP and isn't bleeding."},
		{"Crew bunks","Use an open bunk to rest. Five seconds of continuous rest stops bleeding. Restore 4 HP every 1.5 seconds while you stay in bed."},
		{"Rescue axe","Take it from the emergency locker, equip it and swing within reach of your target. Use it for a close-range rescue when the crew is told to act."},
		{"Survey laser","Aim the barrel with your reticle and fire. Use short, clear shots down the aisle against small threats loose aboard the ship."},
		{"Fire extinguisher","Take one from its wall mount. Equip it, aim at the threat and spray. Refill at a station when you're low on foam."},
		{"Repair planks and hull cutter","Bring a plank from the repair rack to a major breach. Outside, use the suit cutter on a marked hull patch and time three cuts to clear it."},
		{"Dive credits","Depth pays even on a failed dive. Recover the artifact and surface for bonuses. Higher difficulties pay more. Spend credits on traits or permanent abilities."},
	}},
	{"Events",{
		{"Seabed pressure wave","Open a gold seal, then rise until your suit reads CLEAR. Stay high through the pulse or lose up to 6 seconds of oxygen. A second diver can open another seal during the countdown to cancel the wave. Open seals stay open even if you go back for air."},
		{"Two contacts","Below 3,200 m on Normal or higher, a second threat can follow the first. Read the full sonar list. Split stations if you can. Keep the first counter active while dealing with the next cue."},
		{"Cabin blackout","The lights drop and eyes pass the windows. Reset CABIN LIGHTS by the accumulators. If you cannot reach the breaker, use your handheld light until backup power returns."},
		{"Drive overheating","A rising hum means the engine is heating up. Vent the red coolant valve in the Drive Hall or stop propulsion and let it cool. If it stalls, wait for the lockout to end before restarting."},
		{"Knocking bunk","A closed curtain moves in the sleeping quarters. You can leave it alone until the knocking stops. Opening it may reveal a rolled blanket or leave you bleeding. Keep a dressing handy."},
		{"Window crack","Find the leaking window and hold the seal prompt. A small crack needs no plank. A crawler can enter through an open seal."},
		{"Hull breach","Sonar and CCTV cut out after a heavy impact. Take a plank to the damaged section and hit each circle as the ring closes. Patch every breach to bring the instruments back."},
		{"Thruster stall","Propulsion cuts out. Take two divers aft. Brace the working nozzle and keep holding until your teammate finishes the circles on the failed side. Interact again to release. A lone diver can calibrate directly. Restart the drive aboard."},
		{"Pressure surge","Two waves hit in succession. Read the signs over the doors. Follow THROUGH or turn around at TURN BACK. Stay in the green room until impact, then run to the next shelter. Each exposed hit costs up to 22 HP."},
		{"Ballast rupture","Vent the steaming amber wheels beside the doors in the Bridge, Dive Lock and Drive Hall. The signs list the live lines. Split up if you can. Each line still open at zero costs up to 6 hull points."},
		{"Stillwater","When the doors glow green, run to the narrow pipe room between Dive Lock and Drive Hall. Freeze wherever you are on red. Looking around is safe. Moving can cost 14 HP per pass. Be inside the pipe room before the final green countdown ends or lose up to 20 HP."},
		{"Drift Bell","When the Kestrel stops at FD-09, go out the starboard lock. Recover the two amber cores on the bell and bring all divers back through the latch. One diver can get both. Returning in time restores up to 8 battery. A lost bell costs up to 5 hull."},
		{"Beat the bite","The second core wakes the jaws below FD-09. Get everyone back through the latch before they close for up to 12 battery instead of 8. Missed it? Return before the main timer expires to keep the base reward."},
		{"Cover the escape","At the second core the pulse array recharges instantly. Fire once to push the jaws back for four seconds and scatter nearby rays. Solo divers can race straight home."},
		{"Jellyfish Bloom","Green light, drifting sparks and glowing bells mark a safe stretch. It can appear once per dive, on descent or before the last 5,000 m of ascent. Rest or patch leaks. Power and oxygen still drain."},
		{"False echo","A lone UNKNOWN mark can flicker on sonar. Check the next sweep and listen for a second cue before switching stations."},
	}},
}

-- The drawing family is visible on locked cards. Titles and advice unlock independently per player.
Manual.contacts={
	{"Shoal","Fangtooth shoal","school","They crowd lit windows. Turn off the cabin breaker and searchlight. Sonar can drive them away faster."},
	{"Angler","Leviathan angler","fish","At the deep groan, cut the drive. Wait through the sweep of teeth and the low growl. Restart at the clear chime. Its first impact can open hull breaches."},
	{"Squid","Giant squid","squid","Look for its shadow and listen for the rising gurgle. Aim the searchlight toward its bearing and keep the beam on it until it retreats."},
	{"Crawler","Hull crawler","crawler","Scraping and a flashing window mark an entry attempt. Seal that breach. If it grabs a crewmate, aim at the creature and spray the extinguisher."},
	{"Fouling","Barnacle colony","colony","Growth drains battery and hull while it remains attached. Check the suit readout for affected bearings, including the keel. Clear each marked patch with three timed cuts."},
	{"Knockback","The Knockback","ray","Two knocks after a sweep mean it is following the active sonar. Switch sonar off and leave it quiet. If it strikes the sonar head, isolate it at the sonar breaker. Reset the breaker once it clears."},
	{"Hollow","The Hollow","crawler","It scrapes in a vent before moving into the cabin. Put the handheld light straight on it to drive it away, or stand in a working light pool. Use Pull Free if it grabs a crewmate."},
	{"Limpet","Rift Limpet","limpet","Break the latch by completing the input sequence as quickly as possible. Escaping in three seconds or less prevents implantation."},
	{"Skater","Rift Skater","skater","Get close with the axe when a crewmate starts hatching. Swing at the host or hatchling during the rescue window. Use the survey laser if it gets loose, then dress the host's wound."},
	{"Ribbon","Ribbon ray","ray","Each diver draws one. Equip the survey laser issued on exit. Each hit pushes the ray back. Three hits drive it away briefly. One pulse from the Dive Lock covers both divers."},
	{"Pursuer","Deep Pursuer","squid","Return the artifact to the Kestrel promptly. Keep power and propulsion working on the way up. The creature gains ground if you fall behind."},
}

return Manual
