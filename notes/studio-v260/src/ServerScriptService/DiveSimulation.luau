-- All state transitions and resource costs are evaluated by the server.
local Dive = {}
local TARGET_DEPTH = 10000
local DESCENT_RATE = TARGET_DEPTH / (15 * 60)
local ASCENT_RATE = TARGET_DEPTH / (7 * 60)
local RECOVERY_WINDOW = {Easy = 22, Normal = 19, Hard = 16, Nightmare = 14}
local ANGLER_APPROACH = {Easy = 27, Normal = 24, Hard = 21, Nightmare = 18}
local CRAWLER_APPROACH = {Easy = 13, Normal = 11, Hard = 9.5, Nightmare = 8}
local CRAWLER_ENTRY = .47
Dive.targetDepth = TARGET_DEPTH
local MAX_BREACH = 3
local PRESSURE_START_DEPTH = 500
local SECOND_PRESSURE_LEAK_DEPTH = 6000
-- Fangtooth shoal: drawn to cabin light. Hits chip the hull and can crack a section; it never breaches or ends a run.
local SHOAL = {
	Easy = {hit = 3.4, damage = 1.6, crackEvery = 0},
	Normal = {hit = 2.7, damage = 2.2, crackEvery = 5},
	Hard = {hit = 2.2, damage = 2.6, crackEvery = 4},
	Nightmare = {hit = 1.8, damage = 3, crackEvery = 3},
}
local SHOAL_ARRIVAL, SHOAL_STAY, SHOAL_CALM = 9, 32, 7
-- Thruster failure: propulsion is locked off until a diver repairs the seized aft thruster outside.
-- Left alone, the flooded housing cracks a section every FAULT_FLOOD seconds.
local FAULT_FLOOD = {Easy = 110, Normal = 90, Hard = 75, Nightmare = 60}
local faultSides = {"PORT", "STARBOARD"}
local rules = {
	Easy = {pace = 0.80, damage = 0.78, power = 0.85, anglerStrikes = 3, squidSqueezes = 4, squeezeInterval = 7},
	Normal = {pace = 1, damage = 1, power = 1, anglerStrikes = 2, squidSqueezes = 3, squeezeInterval = 6},
	Hard = {pace = 1.28, damage = 1.18, power = 1.12, anglerStrikes = 1, squidSqueezes = 2, squeezeInterval = 5},
	Nightmare = {pace = 1.48, damage = 1.38, power = 1.26, anglerStrikes = 1, squidSqueezes = 1, squeezeInterval = 4},
}
local names = {"shark", "squid", "crawler", "swarm", "shoal", "fault"}
local firstDepth = {shark = 500, squid = 1250, crawler = 2000, swarm = 3000, shoal = 250, fault = 1600}
local patchChance={Easy=.23,Normal=.33,Hard=.43,Nightmare=.53}
local bearings = {"FORE", "STARBOARD", "AFT", "PORT"}
local squidSections = {1, 3, 3, 2}

-- Each run moves every creature's first depth a little, so regulars can't learn the dive by heart.
local function shuffledDepths(rng)
	local out = {}
	for name, depth in firstDepth do out[name] = math.floor(depth * rng:NextNumber(.8, 1.25)) end
	return out
end

function Dive.new(difficulty, crewCount, traits, rng)
	rng = rng or Random.new()
	return {
		firstDepth = shuffledDepths(rng),
		phase = "Descent", difficulty = difficulty, rules = rules[difficulty] or rules.Normal,
		crewCount = crewCount, traits = traits, rng = rng, bag = {},
		depth = 0, maxDepth = TARGET_DEPTH, deepest = 0, battery = 100, hull = 100,
		sonarOn = false, nextPing = 0, engine = true, light = false, aim = 1, cracks = {false, false, false},
		breaches = {0, 0, 0}, breachCauses = {}, systemsOffline = false,
		shark = 0, squid = 0, crawler = 0, swarm = 0, pursuer = 0,
		anglerStrikes = 0, squidSqueezes = 0, squidLatched = false, squeezeRemaining = 0,
		squidSide = 1, crawlerSection = 1, boarded = false, artifact = false,
		shoal = 0, shoalSide = 1, shoalHits = 0, shoalTime = 0, shoalCalm = 0, nextShoalHit = 0, cabinDark = false,
		fault = 0, faultSide = 1,
		coast = 0, sharkPass = 0, repelled = 0, catchup = 0, elapsed = 0,
		nextInfestation = math.huge,
		nextThreat = math.huge, pressureExposure = 0, nextCrack = 110, warning = "Descent underway. Listen for contacts.",
		warningUntil = 7,
	}
end

function Dive.warn(s, message, duration)
	s.warning, s.warningUntil = message, s.elapsed + (duration or 4)
end

local function crack(s)
	local slots = {}
	for index, open in s.cracks do
		if not open then table.insert(slots, index) end
	end
	if #slots == 0 then return end
	local index = slots[s.rng:NextInteger(1, #slots)]
	s.cracks[index] = true
	Dive.warn(s, "Hull fracture in section 0" .. index .. ". Seal the leak.")
end

function Dive.endRun(s, survived, reason, sequence)
	if s.phase == "Results" then return end
	s.phase, s.survived, s.reason = "Results", survived, reason
	s.sequence = sequence
end

local function openBreach(s, cause, preferred)
	local section = preferred or 1
	if not preferred or s.breaches[section] >= MAX_BREACH then
		for i, severity in s.breaches do
			if severity < s.breaches[section] then section = i end
		end
	end
	s.breaches[section] = math.min(MAX_BREACH, s.breaches[section] + 1)
	s.breachCauses[section] = cause
	s.systemsOffline, s.sonarOn, s.echoes, s.pingAt, s.nextPing = true, false, nil, nil, 0
	Dive.warn(s, string.format("%s breach in section %02d. Patch it with a plank. Cameras and sonar offline.", cause, section), 8)
end

-- Manual drills use the same damage and repair paths as a natural leak.
function Dive.startLeak(s,major)
	if major then
		openBreach(s,"Flood")
		Dive.warn(s,"Hull breach. Bring a plank to the damaged section.")
	elseif table.find(s.cracks,false) then
		crack(s)
	else
		return false
	end
	return true
end

function Dive.patchBreach(s, section)
	if s.phase == "Results" or not s.breaches[section] or s.breaches[section] == 0 then return false end
	s.breaches[section] -= 1
	if s.breaches[section] == 0 then s.breachCauses[section] = nil end
	s.hull = math.min(100, s.hull + 11)
	s.systemsOffline = s.breaches[1] + s.breaches[2] + s.breaches[3] > 0
	Dive.warn(s, if s.systemsOffline then "Plank secured. Other breaches remain." else "Hull sealed. Cameras and sonar are available.", 5)
	return true
end

function Dive.repairThruster(s, side)
	if s.phase == "Results" or s.fault <= 0 or side ~= s.faultSide then return false end
	s.fault = 0
	Dive.warn(s, "Thruster repaired. Restart propulsion at the engine lever.", 6)
	return true
end

function Dive.isUnlocked(s, name)
	if name == "pursuer" then return s.recoveryDeadline ~= nil end
	local threshold = (s.firstDepth or firstDepth)[name]
	return threshold ~= nil and s.deepest >= threshold
end

local spacing={shark=100,squid=90,crawler=60,swarm=105,shoal=75,fault=190}
function Dive.spawn(s, name, manual)
	if s.incident or s.jellyBloom or s.knockbackActive then return false end
	if name == "crawler" and s.crawlerRetreat then return false end
	if name=="swarm" and s.elapsed<(s.nextFoulingAt or 0) then return false end
	if not firstDepth[name] or (not manual and not Dive.isUnlocked(s, name)) or s[name] > 0 then return false end
	s[name] = 0.015
	s.lastContact=name
	s.hadThreat=true
	s.cooldowns=s.cooldowns or {}
	s.cooldowns[name]=s.elapsed+spacing[name]
	if name == "shark" then
		s.sharkPass = 0
		-- Alternate the flank on successive passes. The engine lever is on port.
		s.passSide=-(s.passSide or 1)
		Dive.warn(s, "Angler closing on engine noise. Cut propulsion until it passes.", 9)
	elseif name == "squid" then
		s.squidSide = s.patrolSquidSide or s.rng:NextInteger(1, 4)
		s.repelled, s.squidSqueezes, s.squidLatched, s.squeezeRemaining = 0, 0, false, 0
		Dive.warn(s, "Squid silhouette to " .. bearings[s.squidSide] .. ". Train the lamp on it.", 6)
	elseif name == "crawler" then
		s.boarded = false
		s.crawlerStartedAt, s.crawlerBoardAt, s.crawlerEntryWarning = s.elapsed, nil, false
		local open = {}
		for i,value in s.cracks do if value then table.insert(open,i) end end
		s.crawlerSection = #open>0 and open[s.rng:NextInteger(1,#open)] or s.rng:NextInteger(1,3)
		Dive.warn(s, string.format("Worms outside section %02d. Check the window seal.",s.crawlerSection), 7)
	elseif name == "swarm" then
		s.cleanSites={-1,-1,-1,-1}
		s.foulingCandidates={1,2,3,4}
		local first=table.remove(s.foulingCandidates,s.rng:NextInteger(1,4))
		s.cleanSites[first]=0
		s.nextFoulingPatch=s.elapsed+s.rng:NextNumber(11,20)
		Dive.warn(s, "Barnacle growth detected. Check sonar for its location.", 6)
	elseif name == "fault" then
		s.faultSide = s.rng:NextInteger(1, 2)
		s.engine = false
		Dive.warn(s, faultSides[s.faultSide]:sub(1,1) .. faultSides[s.faultSide]:sub(2):lower()
			.. " thruster seized. Propulsion lost. Go outside and repair it.", 9)
	elseif name == "shoal" then
		s.shoalSide = s.rng:NextInteger(1, 4)
		s.shoalTime, s.shoalCalm = 0, 0
		Dive.warn(s, "Fangtooth shoal to " .. bearings[s.shoalSide] .. ". Kill the cabin lights and run sonar.", 7)
	end
	return true
end

-- Space recurring rolls separately from the one-time creature introductions.
-- Run before scheduling and after a state transition. A completed event must
-- not release a queued encounter in the same tick or shorten a longer grace.
function Dive.trackThreats(s)
	local busy=s.occupied or s.incident or s.jellyBloom or s.knockbackActive or s.systemsOffline or s.boarded
	if not busy then
		for _,name in names do if s[name]>0 then busy=true break end end
	end
	if s.hadThreat and not busy then
		s.restAfterThreat=math.max(s.restAfterThreat or 0,s.elapsed+10)
	end
	s.hadThreat=not not busy
	return busy or s.elapsed<(s.restAfterThreat or 0)
end

local function clearForRoll(s)
	if s.phase=="Bottom" or s.crewExposed or s.occupied or s.systemsOffline or s.boarded then return false end
	if s.phase=="Descent" then
		if s.depth>=9450 or (s.pendingContacts and s.pendingContacts[1]) then return false end
		for _,at in s.firstDepth or firstDepth do
			if at>s.deepest and at-s.deepest<=350 then return false end
		end
	end
	if s.phase=="Ascent" and (s.depth<540 or not s.engine or s.catchup>.25) then return false end
	if s.elapsed<(s.restAfterThreat or 0) then return false end
	for _,name in names do if s[name]>0 then return false end end
	return true
end

local function eligible(s,name)
	if name=="fault" and s.phase=="Ascent" then return false end
	return s.elapsed>=(s.cooldowns and s.cooldowns[name] or 0)
end

local function drawContact(s)
	if #s.bag == 0 then
		for _, name in names do
			if Dive.isUnlocked(s, name) then table.insert(s.bag, name) end
		end
		for i = #s.bag, 2, -1 do
			local j = s.rng:NextInteger(1, i)
			s.bag[i], s.bag[j] = s.bag[j], s.bag[i]
		end
	end
	for i = #s.bag, 1, -1 do
		local name=s.bag[i]
		if name~=s.lastContact and eligible(s,name) and Dive.spawn(s,name) then
			table.remove(s.bag,i)
			return true
		end
	end
	table.clear(s.bag)
end

function Dive.knockbackRam(s,first)
	if s.jellyBloom or s.knockbackSonar~="Damaged" then return end
	if first then
		crack(s)
	else
		s.hull=math.max(0,s.hull-9*s.rules.damage)
		if s.hull<=0 then Dive.endRun(s,false,"Repeated impacts collapsed the pressure hull.","Flood") end
	end
end

local function nextContact(s, pace)
	local rising=s.phase=="Ascent"
	local floor,low,high=if rising then 36 else 27,40,56
	if s.difficulty~="Easy" then
		if rising then floor,low,high=34,36,50 else floor,low,high=19,25,36 end
	end
	return s.elapsed+math.max(floor,s.rng:NextNumber(low,high)/(pace*(1+s.depth/TARGET_DEPTH*.15)))
end

-- One staggered follow-up to a recurring contact. Never pair two light counters
-- or ask a solo player to cover both the engine and the searchlight.
local followUps={shark={"shoal","squid"},shoal={"shark","crawler"},squid={"crawler"},crawler={"shoal","squid"}}
local pairOdds={Normal=.58,Hard=.70,Nightmare=.82}

local function safePair(s,primary)
	if not pairOdds[s.difficulty] or s.phase~="Descent" or s.depth<3200 or s.depth>=9000
		or s.hull<=45 or s.battery<=25 or s.crewExposed or s.occupied or s.incident
		or s.jellyBloom or s.knockbackActive or s.systemsOffline or s.boarded or s.crawlerRetreat
		or s.squidLatched or (s.pendingContacts and s.pendingContacts[1])
		or s.elapsed<(s.pairAfter or 0) or s.elapsed<(s.restAfterThreat or 0)
		or not followUps[primary] or s[primary]<=0 then return false end
	for _,name in names do if name~=primary and s[name]>0 then return false end end
	return true
end

local function schedulePair(s)
	local primary=s.lastContact
	if not safePair(s,primary) then return end
	local options={}
	for _,other in followUps[primary] do
		if eligible(s,other) and Dive.isUnlocked(s,other)
			and not (primary=="shark" and other=="squid" and (s.ableCrew or s.crewCount)<2) then
			table.insert(options,other)
		end
	end
	if #options==0 then return end
	if not s.missedPair and s.rng:NextNumber(0,1)>=pairOdds[s.difficulty] then
		s.missedPair=true
		return
	end
	local delay=if primary=="shark" or primary=="crawler" then 5 else 2
	s.followUp={primary=primary,other=options[s.rng:NextInteger(1,#options)],at=s.elapsed+delay}
end

local function advancePair(s)
	local pair=s.followUp
	if not pair then return end
	local solo=(s.ableCrew or s.crewCount)<2
	if not safePair(s,pair.primary) or not eligible(s,pair.other)
		or (solo and pair.primary=="shark" and pair.other=="squid")
		or (solo and (pair.primary=="crawler" or pair.other=="crawler") and table.find(s.cracks,true)) then
		s.followUp=nil
	elseif s.elapsed>=pair.at then
		s.followUp=nil
		if Dive.spawn(s,pair.other) then
			s.missedPair=false
			s.pairAfter=s.elapsed+90
		end
	end
end

local function introduceContacts(s, previousDepth, pace)
	-- Remember milestones crossed during an unresolved threat, including on Nightmare.
	for _,name in names do
		if previousDepth<(s.firstDepth or firstDepth)[name] and Dive.isUnlocked(s,name) then
			s.pendingContacts=s.pendingContacts or {}
			table.insert(s.pendingContacts,name)
		end
	end
	if not s.pendingContacts or not s.pendingContacts[1] or s.elapsed<(s.restAfterThreat or 0) then return end
	if s.incident or s.crewExposed or s.jellyBloom or s.occupied or s.knockbackActive or s.systemsOffline or s.depth>=9450 then return end
	for _,other in names do if s[other]>0 then return end end
	local name=s.pendingContacts[1]
	if not Dive.spawn(s,name) then return end
	table.remove(s.pendingContacts,1)
	table.clear(s.bag)
	s.nextThreat=nextContact(s,pace)
	if name=="crawler" and s.difficulty=="Nightmare" then s.nextInfestation=s.elapsed+8 end
end

local function squeeze(s)
	s.squidSqueezes += 1
	s.squidLatched = true
	s.squeezeRemaining = s.rules.squeezeInterval
	local damage = 17 * s.rules.damage
	if s.squidSqueezes >= s.rules.squidSqueezes or (s.squidSqueezes > 1 and s.hull <= damage) then
		Dive.endRun(s, false, "The giant squid split the cage.", "Squid")
		return
	end
	-- Initial contact in the standard modes always leaves a window to repel it.
	s.hull -= math.min(damage, math.max(0, s.hull - 1))
	openBreach(s, "Squid", squidSections[s.squidSide])
end

local function contacts(s, dt, pace)
	if s.shark > 0 then
		local seconds = (ANGLER_APPROACH[s.difficulty] or ANGLER_APPROACH.Normal) + (s.traits.Baffle and 5 or 0)
		s.shark = math.min(1, s.shark + dt * .915 / seconds)
		if s.shark >= 0.93 then
			if s.engine then
				s.anglerStrikes += 1
				s.hull -= 34 * s.rules.damage
				if s.anglerStrikes >= s.rules.anglerStrikes or s.hull <= 0 then
					Dive.endRun(s,false,"The angler swallowed the damaged cage.","Angler")
					return
				end
				s.shark = 0
				openBreach(s, "Angler")
			else
				s.sharkPass += dt
				if s.sharkPass >= 2.6 then
					s.shark = 0
					if s.phase=="Ascent" then s.restartUntil=s.elapsed+8 end
					Dive.warn(s, "Angler passed. Restart propulsion.")
				end
			end
		end
	end
	if s.squid > 0 then
		if s.light and s.aim == s.squidSide then
			s.repelled += dt
			s.squid = math.max(0.015, s.squid - dt * 0.14)
			if s.repelled >= (s.traits.Optics and 1.9 or 2.8) then
				s.squid, s.squidLatched = 0, false
				Dive.warn(s, "Squid retreating. Conserve the lamp.")
			end
		else
			s.repelled = math.max(0, s.repelled - dt / 2)
			if s.squidLatched then
				s.squid = 1
				s.squeezeRemaining -= dt
				if s.squeezeRemaining <= 0 then squeeze(s) end
			else
				s.squid = math.min(1, s.squid + dt * pace / 24)
				if s.squid >= 1 then squeeze(s) end
			end
		end
	end
	if s.phase == "Results" then return end
	if s.fault > 0 then
		s.engine = false
		s.fault = math.min(1, s.fault + dt / (FAULT_FLOOD[s.difficulty] or FAULT_FLOOD.Normal))
		if s.fault >= 1 then
			s.fault = .5
			s.hull -= math.min(8 * s.rules.damage, math.max(0, s.hull - 1))
			crack(s)
			Dive.warn(s, "Thruster housing flooding. The strain cracked the hull. Repair the thruster outside.", 7)
		end
	end
	if s.shoal > 0 then
		local tune = SHOAL[s.difficulty] or SHOAL.Normal
		s.shoalTime += dt
		s.shoal = math.min(1, s.shoal + dt / SHOAL_ARRIVAL)
		if s.cabinDark and not s.light then
			-- Dark cabin: the fish lose interest; a running sonar drives them off twice as fast.
			s.shoalCalm += dt * (s.sonarOn and 2 or 1)
		else
			s.shoalCalm = math.max(0, s.shoalCalm - dt * .5)
			if s.shoal >= 1 and s.elapsed >= s.nextShoalHit then
				s.nextShoalHit = s.elapsed + tune.hit * s.rng:NextNumber(.8, 1.2) / pace
				s.shoalHits += 1
				s.hull -= math.min(tune.damage * s.rules.damage, math.max(0, s.hull - 1))
				if tune.crackEvery > 0 and s.shoalHits % tune.crackEvery == 0 then crack(s) end
			end
		end
		if s.shoalCalm >= SHOAL_CALM then
			s.shoal = 0
			Dive.warn(s, "The shoal lost the light and scattered. Cabin lights are safe again.")
		elseif s.shoalTime >= SHOAL_STAY then
			s.shoal = 0
			Dive.warn(s, "The fangtooth shoal moved on.")
		end
	end
	if s.crawler > 0 and not s.victim then
		local approach=CRAWLER_APPROACH[s.difficulty] or CRAWLER_APPROACH.Normal
		local approachingFor=s.elapsed-(s.crawlerStartedAt or s.elapsed)
		s.crawler=if s.boarded then s.crawler+dt*pace/26 else .015+(CRAWLER_ENTRY-.015)*math.min(1,approachingFor/approach)
		if not s.boarded and approachingFor>=approach then
			s.crawlerEntryWarning=false
			if not s.cracks[s.crawlerSection] then
				s.crawler = 0
				Dive.warn(s, "Crawler contact fading. The seals held.")
			else
				s.boarded, s.crawlerBoardAt = true, s.elapsed
				Dive.warn(s, "Boarder in section 0" .. s.crawlerSection .. ". Use the extinguisher.", 7)
			end
		elseif not s.boarded and approachingFor>=approach-4
			and not s.crawlerEntryWarning and s.cracks[s.crawlerSection] then
			s.crawlerEntryWarning=true
			Dive.warn(s, string.format("Worms at the open window in section %02d. Seal it now!",s.crawlerSection), 5)
		elseif s.crawler >= 1 then
			s.hull -= 26 * s.rules.damage
			s.battery -= 5
			s.crawler, s.boarded = 0, false
			Dive.warn(s, "The boarder tore through a power conduit.")
		end
	end
	if s.swarm > 0 then
		local candidates=s.foulingCandidates
		if candidates and #candidates>0 and s.elapsed>=s.nextFoulingPatch then
			local index=table.remove(candidates,s.rng:NextInteger(1,#candidates))
			if s.rng:NextNumber(0,1)<(patchChance[s.difficulty] or patchChance.Normal) then
				s.cleanSites[index]=0
			end
			s.nextFoulingPatch=s.elapsed+s.rng:NextNumber(11,20)
		end
		local remaining=0
		for _,cuts in s.cleanSites or {} do
			if cuts>=0 and cuts<3 then remaining+=(3-cuts)/12 end
		end
		if remaining==0 then
			s.swarm,s.foulingCandidates=0,nil
			return
		end
		s.swarm = math.min(1, s.swarm + dt * pace / 18)
		s.battery -= dt * remaining * s.swarm * 0.09 * s.rules.power
		s.hull -= dt * remaining * s.swarm * 0.17 * s.rules.damage
		if s.hull <= 0 then
			Dive.endRun(s,false,"The fouled hull ruptured. The angler followed the wreck.","Flood")
			return
		end
	end
end

-- Progress is crew-wide and persists through a lost diver or an air refill.
local sealDelay={Easy=3.7, Normal=3.25, Hard=2.95, Nightmare=2.75}
function Dive.releaseSeal(s,index,userId)
	if s.phase~="Bottom" or s.salvageTaken or s.recoveryDeadline or not userId then return false end
	if index~=1 and index~=2 and index~=3 then return false end
	local wave=s.sealWave
	if wave and (wave.by==userId or s.elapsed>=wave.ends) then return false end
	local locks=s.openSeals or {}
	if locks[index] then return false end
	s.openSeals=locks
	locks[index]=true
	s.sealCount=(s.sealCount or 0)+1
	if wave then
		s.sealWave=nil
		s.ventedAt=s.sealCount
	else
		local delay=(sealDelay[s.difficulty] or sealDelay.Normal)-.25*(s.sealCount-1)
		s.sealWave={by=userId,ends=s.elapsed+delay,duration=delay}
	end
	return true
end

function Dive.resolveSeal(s)
	if s.phase~="Bottom" or not s.sealWave or s.elapsed<s.sealWave.ends then return false end
	s.sealWave=nil
	s.pulseAt=s.sealCount
	return true
end

function Dive.canRecover(s)
	return s.phase=="Bottom" and not s.salvageTaken and s.sealCount==3 and not s.sealWave
		and (not s.recoveryDeadline or s.elapsed<s.recoveryDeadline)
end

function Dive.pickup(s)
	if not Dive.canRecover(s) then return false end
	s.salvageTaken = true
	if not s.recoveryDeadline then
		s.recoveryWindow = RECOVERY_WINDOW[s.difficulty] or RECOVERY_WINDOW.Normal
		s.recoveryDeadline = s.elapsed + s.recoveryWindow
		s.pursuer = 0.035
	end
	Dive.warn(s, "Something woke up. Get the artifact back through the airlock!", 9)
	return true
end

function Dive.reboard(s)
	if s.phase ~= "Bottom" or not s.salvageTaken or s.elapsed >= s.recoveryDeadline then return false end
	s.artifact, s.phase = true, "Ascent"
	s.coast = if s.engine then 2.7 else 0
	s.catchup = math.min(0.52, s.pursuer * 0.55)
	-- The artifact's first pulse clears the water while the crew gets back to stations.
	s.shark,s.squid,s.shoal,s.squidLatched=0,0,0,false
	s.nextThreat,s.nextInfestation=s.elapsed+42,math.huge
	s.launchUntil=s.elapsed+15
	table.clear(s.bag)
	Dive.warn(s, "Artifact aboard. Keep the engine running and outrun the Pursuer.", 7)
	return true
end

function Dive.pulse(s)
	if s.phase~="Ascent" or s.elapsed<(s.pulseReady or 0) then return false end
	local target
	if s.shark>0 then
		s.shark,s.sharkPass=0,0
		s.restartUntil=s.elapsed+8
		target="Angler diverted"
	elseif s.squid>0 then
		s.squid,s.squidLatched=0,false
		target="Squid released"
	elseif s.catchup>=.08 then
		s.catchup=math.max(0,s.catchup-.28)
		s.pursuer=.035+.965*s.catchup
		s.pulseShield=s.elapsed+7
		target="Pursuer slowed"
	else
		return false
	end
	s.pulseReady=s.elapsed+(if s.traits and s.traits.Relay then 24 else 32)
	s.restAfterThreat=math.max(s.restAfterThreat or 0,s.elapsed+12)
	return target
end

function Dive.scan(s)
	local hits = {}
	if s.shark > 0 then table.insert(hits, s.shark > 0.65 and "ANGLER CLOSE / SILENCE" or "ANGLER INBOUND") end
	if s.squid > 0 then table.insert(hits, "SQUID / " .. bearings[s.squidSide]) end
	if s.crawler > 0 then table.insert(hits, s.boarded and "BOARDER / 0"..s.crawlerSection or "CRAWLER / OUTER HULL") end
	if s.swarm > 0 then table.insert(hits, "FOULING / OUTER HULL") end
	if s.shoal > 0 then table.insert(hits, "SHOAL / " .. bearings[s.shoalSide]) end
	if s.fault > 0 then table.insert(hits, "DRIVE FAULT / " .. faultSides[s.faultSide]) end
	if s.pursuer > 0 then table.insert(hits, "DEEP CONTACT / " .. (s.pursuer > 0.45 and "CLOSING" or "TRAILING")) end
	return #hits > 0 and table.concat(hits, "   •   ") or "Clear water. No contacts in range."
end

function Dive.step(s, dt)
	if s.phase == "Results" then return end
	s.elapsed += dt
	if s.elapsed > s.warningUntil then s.warning = "" end
	local ascent = s.phase == "Ascent"
	if s.phase == "Bottom" and s.recoveryDeadline then
		local progress = 1 - (s.recoveryDeadline - s.elapsed) / s.recoveryWindow
		s.pursuer = 0.035 + 0.965 * math.clamp(progress, 0, 1)
		if s.elapsed >= s.recoveryDeadline then
			Dive.endRun(s, false, "The Pursuer reached the ship before the artifact was brought aboard.", "Pursuer")
			return
		end
	end
	local pace = s.rules.pace * (0.72 + 0.095 * (s.crewCount - 1)) * (ascent and 1.27 or 1)
	Dive.trackThreats(s)
	advancePair(s)
	if s.incident or s.jellyBloom or s.knockbackActive then
		s.nextThreat+=dt
		s.nextInfestation+=dt
	elseif s.elapsed >= s.nextThreat then
		if clearForRoll(s) and drawContact(s) then
			schedulePair(s)
			s.nextThreat=nextContact(s,pace)
		else
			s.nextThreat=s.elapsed+5
		end
	end
	if not s.incident and not s.jellyBloom and not s.knockbackActive and s.elapsed >= s.nextInfestation then
		local first = if s.rng:NextInteger(1, 2) == 1 then "crawler" else "swarm"
		if not ascent and clearForRoll(s) then
			local alt=if first=="crawler" then "swarm" else "crawler"
			if first==s.lastContact then first,alt=alt,first end
			if not (eligible(s,first) and Dive.spawn(s,first)) and alt~=s.lastContact and eligible(s,alt) then Dive.spawn(s,alt) end
		end
		s.nextInfestation=if ascent then math.huge else s.elapsed+s.rng:NextNumber(28,42)
	end
	local cracks, breaches, breachCause = 0, 0, nil
	for i, open in s.cracks do
		if open then cracks += 1 end
		breaches += s.breaches[i]
		breachCause = s.breachCauses[i] or breachCause
	end
	local ambientLimit=if s.depth>=SECOND_PRESSURE_LEAK_DEPTH then 2 else 1
	if not s.incident and s.depth>=PRESSURE_START_DEPTH and cracks<ambientLimit and breaches==0 then
		-- Accumulate exposure at the current depth, so ascending immediately eases pressure.
		local pressure=(s.depth-PRESSURE_START_DEPTH)/(TARGET_DEPTH-PRESSURE_START_DEPTH)
		s.pressureExposure+=dt*s.rules.pace*(.82+1.23*pressure)
		if s.pressureExposure>=s.nextCrack then
			crack(s)
			cracks+=1
			s.pressureExposure=0
			s.nextCrack=s.rng:NextNumber(100,124)
		end
	end
	s.hull -= (cracks * .105 + breaches * .32) * dt * s.rules.damage
	if s.hull <= 0 then
		Dive.endRun(s,false,"The pressure hull collapsed.",if breachCause == "Angler" then "Flood" else breachCause)
		return
	end
	-- A continuous round trip uses 52.8% at Normal before lighting, sonar and contacts.
	s.battery -= dt * (0.010 + (s.engine and 0.026 or 0) + (s.light and 0.09 or 0) + (s.sonarOn and 0.008 or 0)) * s.rules.power * (s.traits.Battery and .8 or 1)
	if not s.jellyBloom then contacts(s, dt, pace) end
	Dive.trackThreats(s)
	if s.phase == "Results" then return end
	if s.battery <= 0 then Dive.endRun(s, false, "The cage lost its last reserve of power.") return end
	if s.hull <= 0 then Dive.endRun(s, false, "The pressure hull collapsed.") return end
	local efficiency = math.min(1, 0.62 + s.hull * 0.006) * math.min(1, 0.65 + s.battery * 0.02)
	local speed = (ascent and ASCENT_RATE or DESCENT_RATE) * efficiency * (not ascent and s.traits.Baffle and 0.95 or 1)
	if ascent then
		if s.engine then s.coast = 2.7 else s.coast = math.max(0, s.coast - dt) end
		local thrust = s.engine and 1 or 0.62 * s.coast / 2.7
		s.depth = math.max(0, s.depth - speed * thrust * dt)
		s.ascentPanic = s.ascentPanic or s.depth <= 5000
		if s.ascentPanic then s.jellyBloom=nil end
		-- Correct silence is safe through the pass and a short run back to propulsion.
		local protected=s.jellyBloom or s.shark>0 or (s.fault or 0)>0 or s.elapsed<(s.restartUntil or 0)
			or s.elapsed<(s.pulseShield or 0) or s.elapsed<(s.launchUntil or 0)
		if s.engine and efficiency > 0.72 then
			s.catchup = math.max(0, s.catchup - dt * 0.095)
		elseif not protected and (s.coast <= 0 or s.engine) then
			s.catchup += dt * pace * (s.engine and 0.018 or 0.064) * (s.ascentPanic and 1.45 or 1)
		end
		s.pursuer = 0.035 + 0.965 * math.min(1, s.catchup)
		if s.catchup >= 1 then Dive.endRun(s, false, "The Pursuer dragged the stalled cage into the trench.", "Pursuer")
		elseif s.depth <= 0 then Dive.endRun(s, true, "The Kestrel surfaced with the artifact.", "SurfaceRescue") end
	elseif s.phase == "Descent" and s.engine and not (s.incident and s.incident.kind=="Bell") then
		local previousDepth = s.deepest
		s.depth = math.min(TARGET_DEPTH, s.depth + speed * dt)
		s.deepest = math.max(s.deepest, s.depth)
		if s.deepest > previousDepth then introduceContacts(s, previousDepth, pace) end
		if s.depth >= TARGET_DEPTH then
			s.phase = "Bottom"
			Dive.warn(s, "Seabed reached. Open three seals around the beacon. Rise above each pressure wave!", 12)
		end
	end
end

return Dive
