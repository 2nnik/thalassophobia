local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Prompts = game:GetService("ProximityPromptService")
local PhysicsService = game:GetService("PhysicsService")
local RunService = game:GetService("RunService")

local Dive = require(script.Parent:WaitForChild("DiveSimulation"))
local Exterior = require(script.Parent:WaitForChild("DiveExterior"))
local Sensors = require(script.Parent:WaitForChild("DiveSensors"))
local World = require(script.Parent:WaitForChild("DiveWorld"))
local Lobby = require(script.Parent:WaitForChild("DiveLobby"))
local Career = require(script.Parent:WaitForChild("DiveCareer"))
local Extinguisher = require(script.Parent:WaitForChild("DiveExtinguisher"))
local Breach = require(script.Parent:WaitForChild("DiveBreach"))
local Tandem = require(script.Parent:WaitForChild("DiveTandem"))
local site = workspace:WaitForChild("Thalassa")
local net = ReplicatedStorage:WaitForChild("DiveNet")
local feed = net:WaitForChild("Feed")
Exterior.init(site,feed)
local active, settling
local Parasite=require(script.Parent:WaitForChild("DiveParasite"))
local Reserve=require(script.Parent:WaitForChild("DiveReserve"))
local Shop=require(script.Parent:WaitForChild("DiveShop"))
local Medical=require(script.Parent:WaitForChild("DiveMedical"))
local GuideStation=require(script.Parent:WaitForChild("DiveGuideStation"))
GuideStation.install(site)
local Intercom=require(script.Parent:WaitForChild("DiveIntercom"))
local PressureRig=require(script.Parent:WaitForChild("DivePressureRig"))
local Salvage=require(script.Parent:WaitForChild("DiveSalvage"))
local pressureRig,salvage
local JellyBloom=require(script.Parent:WaitForChild("DiveJellyBloom"))
local CabinScares=require(script.Parent:WaitForChild("DiveCabinScares"))
local Knockback=require(script.Parent:WaitForChild("DiveKnockback"))
local KnockbackRig=require(script.Parent:WaitForChild("DiveKnockbackRig"))
local parasiteNet=Instance.new("RemoteEvent")
parasiteNet.Name,parasiteNet.Parent="Parasite",net
local parasite,medical,intercom
local jellyBloom,cabinScares
local knockback,knockbackRig
local members, receipts, throttles, held = {}, {}, {}, {}
local runNumber = 0
local Events=require(script.Parent:WaitForChild("DiveEventCommands"))
-- Only the server-side Cmdr bridge can call this hook.
local adminHook=Instance.new("BindableFunction")
adminHook.Name,adminHook.Parent="DiveAdmin",game:GetService("ServerStorage")
adminHook.OnInvoke=function(action,value,player,round)
	if action=="StartEvent" then
		return Events.start({
			state=active,settling=settling,members=members,round=runNumber,dive=Dive,
			rig=pressureRig,cabin=cabinScares,bloom=jellyBloom,knockback=knockback,parasite=parasite,
		},player,value,round)
	end
	if action~="SetDepth" or type(value)~="number" then return false,"Unknown admin action." end
	if not active or (active.phase~="Descent" and active.phase~="Ascent") then return false,"No dive is descending or ascending right now." end
	local depth=math.clamp(math.floor(value),0,Dive.targetDepth-1)
	active.depth,active.deepest=depth,math.max(active.deepest,depth)
	return true,("Depth set to %d m."):format(depth)
end
local sceneIdle = Dive.new("Normal", 1, {})
sceneIdle.phase, sceneIdle.engine = "Lobby", false
local settle, down
local OPENING_SECONDS = 20 + 2.7 -- prison intake, then waking aboard the Kestrel
local CREW_GRACE_SECONDS = 45
local cueDuration = {WormRescue=.95,WormDeath=2.8,Angler=8,Squid=13,Flood=15,Pursuer=12,SurfaceRescue=23}

local function closeOptics(m)
	if m.opticsHold then m.opticsHold:Destroy() end
	m.opticsMode,m.opticsHold=nil,nil
end

local function atOptics(m,root)
	return root and m.opticsHold and m.opticsHold.Parent==root
end

local function cue(p,kind,duration,section,position)
	if p.Parent == Players then
		feed:FireClient(p,"Cinematic",{kind=kind,duration=duration,section=section,position=position,
			startedAt=workspace:GetServerTimeNow()})
	end
end

local function notice(p, msg)
	if p.Parent == Players then feed:FireClient(p, "Notice", msg) end
end

local function relocate(p, name, offset)
	local marker = site:FindFirstChild(name, true)
	local character = p.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not marker then return false end
	character:PivotTo(marker.CFrame * CFrame.new(offset or Vector3.zero))
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	return true
end

local function releaseBerth(m)
	if m.berth then m.berth:Destroy() m.berth=nil end
end

local function takeBerth(p,m)
	if not relocate(p,"CageSpawn",m.berthOffset) then return end
	local root=p.Character.HumanoidRootPart
	if m.berth and m.berth.Parent==root then return end
	releaseBerth(m)
	local weld=Instance.new("WeldConstraint")
	weld.Name="DiveWakeHold"
	weld.Part0,weld.Part1=site.ShipEnvelope,root
	weld.Parent=root
	m.berth=weld
end

local function releaseThrusterBrace(m)
	if not m.thrusterBrace then return end
	if m.swim and m.swim.root then m.swim.root:SetAttribute("DiveBracing",nil) end
	m.thrusterBrace=nil
	Exterior.releaseBrace(m)
end

local function releaseTether(p,m)
	releaseThrusterBrace(m)
	Exterior.stopSwim(p,m)
	if m.rope then m.rope:Destroy() end
	if m.anchor then m.anchor:Destroy() end
	if m.attach then m.attach:Destroy() end
	m.rope, m.anchor, m.attach, m.outside = nil, nil, nil, false
	m.tetherSlot=nil
end

local function clearExtinguisher(m)
	if m.extinguisher then m.extinguisher:Destroy() end
	m.extinguisher,m.charges=nil,0
end

local function stopPatch(s,p,m)
	local repair=m.breachRepair
	if not repair then return end
	if repair.kind=="Thruster" then
		m.repairPart=nil
		Exterior.releaseBrace(m)
	elseif s.repairOwners[repair.section]==p then
		s.repairOwners[repair.section]=nil
	end
	m.breachRepair=nil
end

local function atBreach(p,section)
	local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	local part=site.Stations["Section"..section]["Breach patch point"]
	return root and (root.Position-part.Position).Magnitude<=8
end

local function nearNozzle(p,m,part)
	local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	if not m.outside or not m.swim or not root or not part or not part:IsDescendantOf(site) then return false end
	local position=if part:IsA("Attachment") then part.WorldPosition else part.Position
	return (root.Position-position).Magnitude<=9
end

local function refreshThrusterRepair(s)
	local previous=s.thrusterRepair
	if not previous and (s.fault or 0)<=0 then return end
	local eligible,holding=0,false
	for p,m in members do
		local human=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if p.Parent~=Players or not m.alive or m.intakeId or m.grab or m.emerging or not human or human.Health<=0 then continue end
		eligible+=1
		if previous and previous.holder==p then
			holding=nearNozzle(p,m,m.thrusterBrace) and m.swim.root.Anchored
		end
	end
	local wasPaired=previous and previous.paired
	local released=Tandem.update(s,eligible,holding)
	if released and members[released] then releaseThrusterBrace(members[released]) end
	local current=s.thrusterRepair
	if current and not previous and current.paired then
		Dive.warn(s,"Propulsion stalled. One diver braces the opposite thruster while the other calibrates the failed nozzle.",10)
	elseif current and wasPaired and not current.paired then
		Dive.warn(s,"Stabilizer disengaged. One diver can now calibrate the failed nozzle.",7)
	end
end

local function atRepair(p,m,s,repair)
	if repair.kind~="Thruster" then return not m.outside and atBreach(p,repair.section) end
	return s.faultSide==repair.section and Tandem.canCalibrate(s,p) and nearNozzle(p,m,m.repairPart)
end

local function releaseGrab(p,m,s)
	local grip=m.grab
	if not grip then return end
	m.grab=nil
	grip.weld:Destroy()
	if grip.humanoid.Parent and grip.root:IsDescendantOf(p.Character or workspace) then
		grip.humanoid.WalkSpeed,grip.humanoid.AutoRotate=grip.speed,grip.autoRotate
	end
	if s.victim==p then s.victim,s.crawlerGrip=nil,nil end
end

local function tether(p, m, slot)
	local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local anchor = Instance.new("Attachment")
	anchor.Name = "DiveLifelineAnchor"
	anchor.Position=Vector3.new(0,if slot==1 then .38 else -.38,0)
	anchor.Parent = site.TetherAnchor
	local attach = Instance.new("Attachment")
	attach.Name,attach.Position,attach.Parent="EVA harness",Vector3.new(0,-.38,.35),root
	local rope=Instance.new("RopeConstraint")
	rope.Name,rope.Attachment0,rope.Attachment1="Kestrel lifeline",anchor,attach
	rope.Length,rope.Restitution,rope.Thickness=Exterior.TETHER_LENGTH,0,.115
	rope.Color,rope.Visible,rope.Parent=BrickColor.new("Bright orange"),true,attach
	m.rope, m.anchor, m.attach, m.outside = rope, anchor, attach, true
	m.tetherSlot=slot
	m.oxygen = m.maxOxygen
	local offset=if slot==1 then Vector3.zero else Vector3.new(0,-3.5,0)
	if not relocate(p,"OutsideSpawn",offset) or not Exterior.startSwim(p,m,active) then releaseTether(p,m) end
end

local public = {"phase","difficulty","depth","maxDepth","battery","hull","engine","light","aim","cracks","shark","squid","crawler","swarm","pursuer","squidSide","crawlerSection","crawlerEntryWarning","boarded","warning","coast","artifact","breaches","systemsOffline","anglerStrikes","squidLatched","shoal","shoalSide","shoalHits","cabinDark","fault","faultSide"}
local function intakeVotes()
	local votes,crew=0,0
	for p,m in members do
		if m.alive and p.Parent==Players then
			crew+=1
			if m.skipIntake then votes+=1 end
		end
	end
	return votes,math.max(1,math.ceil(crew/2))
end

local function sendSnapshot(p, m, s)
	local out = {}
	for _,key in public do out[key] = s[key] end
	out.ascentPanic=s.ascentPanic==true and s.phase=="Ascent"
	if s.surfaceOpen then out.phase="Surface" end
	out.battery, out.hull = math.max(0,s.battery), math.max(0,s.hull)
	out.alive, out.outside, out.maxOxygen = m.alive, m.outside, m.maxOxygen
	if p:GetAttribute("DiveEventAdmin")==true and active==s then out.adminRound=runNumber end
	out.kitEvent=if m.kitEvent and s.elapsed-m.kitEvent.at<2 then m.kitEvent else nil
	out.lives = if m.lives==math.huge then -1 else m.lives
	out.respawning = m.respawning
	out.intakeId = m.intakeId
	out.jellyBloom=s.jellyBloom
	if m.alive and not m.intakeId then
		if s.shark>0 and not s.engine and s.sharkPass>0 then
			out.passSide=s.passSide
			out.passStart=workspace:GetServerTimeNow()-s.sharkPass
		end
		local bell=s.incident
		if bell and bell.kind=="Bell" and bell.rising then
			local origin=workspace:GetServerTimeNow()-s.elapsed
			out.undertow={start=origin+bell.rising,deadline=origin+bell.snapAt,
				snap=bell.taken and origin+bell.taken,covered=bell.covered}
		end
	end
	if pressureRig then out.incidentOrder=pressureRig:order(s,p,m) end
	local event=s.incident
	if event and event.kind=="Watch" and event.scanning and m.alive and not m.outside then
		out.eyeSide=event.side
		out.eyeStart=workspace:GetServerTimeNow()-(s.elapsed-event.started)
	end
	out.knockbackSonar=s.knockbackSonar
	if m.intakeId then
		out.skipVotes,out.skipNeeded=intakeVotes()
		out.skipVoted=m.skipIntake==true
	end
	out.oxygen = m.outside and m.oxygen or nil
	out.carryingArtifact = s.artifactCarrier == p
	out.crewCarrying = s.artifactCarrier ~= nil
	if s.phase=="Bottom" then World.sealSnapshot(s,m,p,out) end
	local repair=s.thrusterRepair
	if repair then
		out.pairedRepair=repair.paired
		out.braceHeld=repair.holder~=nil
		out.bracing=repair.holder==p
	end
	out.charges, out.capacity = m.charges,m.capacity
	out.hasExtinguisher = m.extinguisher~=nil and m.extinguisher.Parent~=nil
	out.extinguisherEquipped = out.hasExtinguisher and m.extinguisher.Parent==p.Character
	out.planks,out.breachRepair=m.planks,m.breachRepair
	out.sonarOn, out.sonarRange = s.sonarOn, Sensors.range
	out.cameraView = m.opticsMode=="Camera"
	out.searchlightView = m.opticsMode=="Light"
	if s.sonarOn and not m.outside then out.echoes, out.pingAt = s.echoes,s.pingAt end
	Exterior.snapshot(p,m,s,out)
	feed:FireClient(p,"Dive",out)
end

local function recalculate(s)
	local crew, traits = 0, {}
	for p,m in members do
		if m.alive and p.Parent == Players then
			crew += 1
			if m.trait ~= "" then traits[m.trait] = true end
		end
	end
	s.crewCount, s.traits = math.max(1,crew), traits
	return crew
end

local function sync(s)
	refreshThrusterRepair(s)
	if s.systemsOffline then
		s.sonarOn,s.echoes=false,nil
		for _,m in members do
			if m.opticsMode=="Camera" then closeOptics(m) end
		end
	end
	World.update(s)
	if Sensors.pulse(s,members) and knockback then
		local kind,count=knockback:pulse(s)
		if kind then
			knockbackRig:cue(kind,count)
			if kind=="Knock" or kind=="Strike" then s.knockbackHeard=true end
		end
		if kind=="Strike" then World.update(s) end
	end
	GuideStation.recordCrew(s,members,site,World.predatorNear)
	for p,m in members do
		if p.Parent == Players then sendSnapshot(p,m,s) end
	end
end

local function living(p)
	local m=members[p]
	return m and m.alive and not m.intakeId and not settling
end
local function exposed(p)
	return living(p) and members[p].outside and active.phase=="Descent" and active.depth<9450
		and active.shark==0 and active.squid==0 and (active.fault or 0)==0 and not active.boarded
end

local function holdEmerging(p,duration)
	local m=members[p]
	local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	if not root or not m or not m.alive or m.intakeId or m.grab or m.emerging then return false end
	if medical then medical:wake(p,true) end
	stopPatch(active,p,m)
	closeOptics(m)
	local swim,weld=m.swim,nil
	if m.outside then
		Exterior.input(p,m,active,"CleanCancel")
		releaseThrusterBrace(m)
		if not Exterior.brace(m) then return false end
	else
		weld=Instance.new("WeldConstraint")
		weld.Name,weld.Part0,weld.Part1,weld.Parent="DiveEmergenceHold",site.HullMotion,root,root
	end
	m.emerging=true
	task.delay(duration,function()
		if weld then weld:Destroy() end
		m.emerging=nil
		if swim and members[p]==m and m.swim==swim then Exterior.releaseBrace(m) end
	end)
	sendSnapshot(p,m,active)
	return true
end
parasiteNet.OnServerEvent:Connect(function(p,action,key)
	if parasite and living(p) then parasite:input(p,action,key) end
end)

local LIVES = {Easy=math.huge, Normal=3, Hard=1, Nightmare=0}
local function start(party, difficulty)
	if active or settling or #party == 0 or #party > 4 then return false end
	local crew = {}
	for _,p in party do
		if p.Parent == Players and not crew[p] then
			local trait = Lobby.trait(p) or ""
			local capacity = trait == "Tank" and 5 or 3
			crew[p] = {alive=true, outside=false, kit=Lobby.kit(p), trait=trait, charges=0, capacity=capacity,planks=0,
				maxOxygen=trait == "Diver" and 105 or 80, lastAction={}, lives=LIVES[difficulty] or 0}
		end
	end
	if next(crew) == nil then return false end
	members = crew
	active = Dive.new(difficulty, #party, {})
	jellyBloom=JellyBloom.new()
	pressureRig=PressureRig.new(site)
	salvage=Salvage.new(site,GuideStation.recordContact)
	cabinScares=CabinScares.new(site,function(p) if medical then medical:wound(p) end end,nil,difficulty)
	knockback,knockbackRig=Knockback.new(),KnockbackRig.start(site)
	active.engine=false
	active.warning,active.warningUntil="Start propulsion at the engine console.",12
	intercom=Intercom.start(site,crew)
	active.repairOwners={}
	runNumber+=1
	active.boarding=true
	local roster={}
	recalculate(active)
	for p,m in crew do
		table.insert(roster,p)
		Reserve.check(p,m,difficulty,function()
			return members[p]==m and not settling and p.Parent==Players
		end)
	end
	parasite=Parasite.start(roster,difficulty,site,parasiteNet,GuideStation.recordContact)
	medical=Medical.start(roster,difficulty,site,function(p,kind,target)
		if not living(p) then return false end
		if salvage and salvage:strike(active,members[p],kind,target) then return true end
		return parasite and parasite:strike(p,kind,target)
	end,function(p)
		local m=members[p]
		return active and not settling and active.phase~="Surface" and m and m.alive and not m.intakeId
			and not m.outside and not m.grab and not m.opticsHold and not m.breachRepair and not m.emerging
	end,active.traits.Medic)
	for index,p in party do
		local m=members[p]
		if m then
			receipts[p] = nil
			m.intakeId=runNumber
			m.berthOffset=Vector3.new((index-1)%2 * 2.5,0,math.floor((index-1)/2) * 2.5)
			takeBerth(p,m)
		end
	end
	sync(active)
	return true
end

local function finishResults(s)
	if active ~= s then return end
	World.surfaceHatch(false)
	local groups = {{},{}}
	for p,m in members do
		closeOptics(m)
		releaseBerth(m)
		stopPatch(s,p,m)
		releaseGrab(p,m,s)
		clearExtinguisher(m)
		releaseTether(p,m)
		if p.Parent == Players then
			table.insert(groups[(s.survived and m.alive) and 1 or 2],p)
			relocate(p,"LobbySpawn")
		end
	end
	for index,group in groups do
		if #group == 0 then continue end
		local survived = index == 1
		local payouts,recaps = Lobby.finish(group, s.deepest, s.artifact, survived, s.difficulty,members)
		for _,p in group do
			if p.Parent == Players then
				local r = {survived=survived,reason=members[p].death or s.reason,depth=math.floor(s.deepest),
					duration=math.floor(s.elapsed or 0),lastDepth=math.floor(s.depth or 0),
					career=recaps[p.UserId],artifact=s.artifact,money=payouts[p.UserId] or 0,difficulty=s.difficulty}
				receipts[p] = r
				feed:FireClient(p,"Results",r)
			end
		end
	end
	members, active, settling = {}, nil, false
	World.resetDepth()
	World.update(sceneIdle)
end

local function dropArtifact(s,p)
	if s.artifactCarrier ~= p then return end
	s.artifactCarrier, s.salvageTaken = nil, false
	Dive.warn(s,"The artifact fell back to the seabed. The Pursuer is still closing.",6)
end

local function beginRescueScene(p,m,s)
	if not m.alive or m.surfaceScene or p.Parent~=Players then return end
	m.surfaceScene=true
	cue(p,"SurfaceRescue",cueDuration.SurfaceRescue)
end

local function finishSurfaceBoarding(s)
	if active~=s or not s.surfaceOpen then return end
	for p,m in members do
		if m.alive and p.Parent==Players and not m.surfaceScene then return end
	end
	s.surfaceOpen=false
	World.surfaceHatch(false)
	task.delay(cueDuration.SurfaceRescue+.22,function() finishResults(s) end)
end

settle = function(s)
	GuideStation.closeAll()
	if active ~= s or settling then return end
	settling=true
	jellyBloom=nil
	if pressureRig then pressureRig:destroy(); pressureRig=nil end
	if salvage then salvage:destroy(); salvage=nil end
	if cabinScares then cabinScares:destroy(); cabinScares=nil end
	if knockbackRig then knockbackRig:destroy(); knockbackRig,knockback=nil,nil end
	if intercom then intercom:destroy(); intercom=nil end
	if parasite then parasite:destroy(); parasite=nil end
	if medical then medical:destroy(); medical=nil end
	local kind=s.sequence
	if kind=="SurfaceRescue" then
		s.surfaceOpen=true
		s.engine,s.sonarOn,s.light,s.pursuer=false,false,false,0
		World.resetDepth()
		World.update(s)
		World.surfaceHatch(true)
		for p,m in members do
			closeOptics(m)
			stopPatch(s,p,m)
			releaseGrab(p,m,s)
			if m.outside then
				releaseTether(p,m)
				relocate(p,"InsideLockSpawn")
			end
			if p.Parent==Players then sendSnapshot(p,m,s) end
		end
		task.delay(18,function()
			if active~=s or not s.surfaceOpen then return end
			for p,m in members do beginRescueScene(p,m,s) end
			finishSurfaceBoarding(s)
		end)
		finishSurfaceBoarding(s)
		return
	end
	if kind then
		local model=site.Contacts[if kind=="Squid" then "GiantSquid" elseif kind=="Pursuer" then "Pursuer" else "Leviathan"]
		for p,m in members do
			closeOptics(m)
			stopPatch(s,p,m)
			releaseGrab(p,m,s)
			if m.alive then cue(p,kind,cueDuration[kind],s.crawlerSection,model:GetPivot().Position) end
		end
		task.delay(cueDuration[kind]+.2,function() finishResults(s) end)
	else
		finishResults(s)
	end
end

local DEATH_TIME = 4.2
local function crewDying()
	for _,m in members do if m.dying then return true end end
	return false
end
down = function(p, reason)
	local s,m = active,members[p]
	if not s or settling or not m or not m.alive then return end
	local wasOutside = m.outside
	if wasOutside and s.incident and s.incident.kind=="Bell" then s.incident.diverLost=true end
	m.lostLife=true
	m.alive, m.death = false, reason
	if medical then medical:remove(p) end
	closeOptics(m)
	m.intakeId=nil
	releaseBerth(m)
	dropArtifact(s,p)
	stopPatch(s,p,m)
	releaseGrab(p,m,s)
	clearExtinguisher(m)
	releaseTether(p,m)
	-- Respawns per diver (Easy unlimited, Normal 3, Hard 1, Nightmare 0). The body is held for the
	-- client's death animation, then the diver wakes in the cage or leaves for the lobby as before.
	local respawn = (m.lives or 0) > 0
	-- Out of lives on Normal/Hard: DiveShop opens a short Emergency Revive window; the crew waits for it.
	local offered = not respawn and Shop.offer(p, m, s.difficulty, members)
	if respawn then m.lives -= 1 elseif not offered then notice(p, reason) end
	m.dying, m.respawning = true, respawn
	local body = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	if body then body.Anchored = true end
	feed:FireClient(p, "Death", {reason=reason, respawn=respawn, left=if m.lives==math.huge then -1 else m.lives, time=DEATH_TIME, outside=wasOutside})
	sendSnapshot(p,m,s)
	task.delay(DEATH_TIME, function()
		if offered then
			respawn = Shop.await(p)
			if not respawn and p.Parent == Players then notice(p, reason) end
		end
		m.dying, m.respawning = false, false
		local character = p.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then root.Anchored = false end
		if active ~= s or settling or members[p] ~= m or p.Parent ~= Players then return end
		if respawn then
			m.alive, m.death, m.oxygen = true, nil, m.maxOxygen
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if medical then medical:readmit(p) end
			if humanoid and humanoid.Health > 0 then
				-- Oxygen and scripted kills can leave the old Humanoid alive.
				humanoid.Health=humanoid.MaxHealth
				relocate(p,"CageSpawn",m.berthOffset)
			else p:LoadCharacter() end
		else
			relocate(p,"LobbySpawn")
		end
		if recalculate(s) == 0 and not crewDying() then
			Dive.endRun(s, false, reason)
			settle(s)
		else
			sendSnapshot(p,m,s)
		end
	end)
end

local function validPrompt(p, prompt)
	local m = members[p]
	local action=prompt:GetAttribute("Action")
	if not active or (settling and (not active.surfaceOpen or action~="Airlock")) or not m or m.intakeId or not m.alive or m.grab or m.breachRepair or m.emerging or not prompt.Enabled or not prompt:IsDescendantOf(site) then return end
	local base = prompt:FindFirstAncestorWhichIsA("BasePart")
	local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	if not base or not root then return end
	local position = prompt.Parent:IsA("Attachment") and prompt.Parent.WorldPosition or base.Position
	if (root.Position-position).Magnitude > prompt.MaxActivationDistance+2 then return end
	return action
end

local FOAM_RANGE = 14
local function sprayFoam(nozzlePart, direction, distance)
	local nozzle=Instance.new("Attachment")
	nozzle.Name="Foam discharge"
	nozzle.Parent=nozzlePart
	nozzle.WorldCFrame=CFrame.lookAt(nozzlePart.Position,nozzlePart.Position+direction)
	local foam=Instance.new("ParticleEmitter")
	foam.Texture="rbxasset://textures/particles/smoke_main.dds"
	foam.EmissionDirection=Enum.NormalId.Front
	foam.Color=ColorSequence.new(Color3.fromRGB(235,248,242),Color3.fromRGB(151,198,205))
	foam.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.18),NumberSequenceKeypoint.new(.25,.55),NumberSequenceKeypoint.new(1,1.25)})
	foam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.07),NumberSequenceKeypoint.new(.66,.27),NumberSequenceKeypoint.new(1,1)})
	local speed=math.clamp(distance*2.6,3,34)
	foam.Lifetime,foam.Speed=NumberRange.new(.24,.43),NumberRange.new(speed*.72,speed)
	foam.Rate,foam.LightEmission,foam.LightInfluence=142,.22,.28
	foam.SpreadAngle,foam.Acceleration=Vector2.new(14,14),Vector3.new(0,-9,0)
	foam.Parent=nozzle
	foam:Emit(16)
	local hiss=Instance.new("Sound")
	hiss.Name,hiss.SoundId="Foam pressure","rbxasset://sounds/action_swim.mp3"
	hiss.RollOffMaxDistance,hiss.Volume,hiss.PlaybackSpeed=37,.76,1.38
	hiss.Parent=nozzle
	hiss:Play()
	task.delay(.53,function() if foam.Parent then foam.Enabled=false end end)
	game:GetService("Debris"):AddItem(nozzle,1.6)
end

local function aimAtCrawler(origin,direction,pose)
	local torso=pose:PointToWorldSpace(Vector3.new(0,.8,-.25))
	local toTorso=torso-origin
	local distance=toTorso:Dot(direction)
	if distance<=0 or distance>FOAM_RANGE or (toTorso-distance*direction).Magnitude>1.85 then return end
	return origin+direction*distance
end

local function discharge(p,direction)
	local s,m=active,members[p]
	if not s or settling or not m or m.intakeId or not m.alive or m.outside
		or m.grab or m.breachRepair or m.opticsMode or typeof(direction)~="Vector3" then return end
	local size=direction.Magnitude
	if not (size>.95 and size<1.05) then return end
	local character,tool=p.Character,m.extinguisher
	if not character or not tool or tool.Parent~=character or m.charges<=0 then return end
	local head=character:FindFirstChild("Head")
	local nozzle=tool:FindFirstChild("Foam nozzle")
	if not head or not nozzle then return end
	local now=os.clock()
	if (m.nextFoam or 0)>now then return end
	m.nextFoam=now+.68
	local ray=RaycastParams.new()
	local ignore={site.Contacts}
	for player in members do if player.Character then table.insert(ignore,player.Character) end end
	ray.FilterDescendantsInstances=ignore
	ray.RespectCanCollide=true
	local crawler=site.Contacts.CrackCrawler
	local pose=s.crawlerGrip or crawler:GetPivot()
	local hit=s.boarded and aimAtCrawler(head.Position,direction.Unit,pose)
	local victim=s.victim
	local trapped=victim and members[victim]
	m.charges-=1
	local reach=workspace:Raycast(head.Position,direction.Unit*FOAM_RANGE,ray)
	local endAt=if reach then reach.Position else head.Position+direction.Unit*FOAM_RANGE
	local jet=endAt-nozzle.Position
	local obstruction=workspace:Raycast(nozzle.Position,jet,ray)
	sprayFoam(nozzle,if jet.Magnitude>.1 then jet.Unit else direction.Unit,if obstruction then obstruction.Distance else jet.Magnitude)
	if hit and (not reach or reach.Distance>(hit-head.Position).Magnitude-.12)
		and not workspace:Raycast(nozzle.Position,hit-nozzle.Position,ray)
		and not (trapped and trapped.grab and trapped.grab.fatal) then
		s.crawlerRetreat={from=site.ShipEnvelope.CFrame:ToObjectSpace(pose),started=s.elapsed}
		if trapped then
			releaseGrab(victim,trapped,s)
			cue(victim,"WormRescue",cueDuration.WormRescue,s.crawlerSection,pose.Position)
		end
		s.crawler, s.boarded = 0, false
		Dive.warn(s,"The crawler recoiled and fled through the grate.")
	end
	sync(s)
end

local function interact(p, action, prompt)
	local m,s = members[p],active
	if not m or not s or settling or not m.alive or m.grab or m.breachRepair then return end
	if m.cleaning or m.opticsMode then return end
	local cleanIndex = tonumber(action:match("^Clean([1-4])$"))
	local thrusterSide = tonumber(action:match("^Thruster([12])$"))
	local seal=tonumber(action:match("^Seal([123])$"))
	local exterior = seal~=nil or cleanIndex ~= nil or thrusterSide ~= nil or action == "Return" or action == "Artifact" or action=="BellCore"
	if exterior ~= m.outside then return end
	if m.thrusterBrace and not thrusterSide and action~="Return" then return end
	if (m.lastAction[action] or -2) + 0.35 > s.elapsed then return end
	m.lastAction[action] = s.elapsed
	if (action=="BellCore" or action=="Repulse") and salvage then
		salvage:interact(s,p,m,prompt)
		return
	end
	if action=="VentBallast" and pressureRig then
		pressureRig:vent(s,p,m,prompt)
		return
	end
	if action=="FieldGuide" then
		if not p.Character:GetAttribute("DiveSleeping") then
			local view=GuideStation.open(p)
			if view then feed:FireClient(p,"FieldGuide",view) end
		end
		return
	end
	local patchSection=tonumber(action:match("^Patch([1-3])$"))
	if action=="Planks" then
		if m.planks>=3 then notice(p,"You can carry three planks.") return end
		m.planks+=1
		notice(p,("Repair plank collected (%d / 3)."):format(m.planks))
	elseif patchSection then
		if s.breaches[patchSection]<=0 or not atBreach(p,patchSection) then return end
		if m.planks<=0 then notice(p,"Take a plank from the amber rack by the bridge.") return end
		if s.repairOwners[patchSection] then notice(p,"A crewmate is fitting a plank here.") return end
		m.breachRepair=Breach.newChallenge(s.difficulty,patchSection)
		if m.trait=="Welder" then m.breachRepair.window*=1.25 end
		s.repairOwners[patchSection]=p
	elseif action == "Cabin" then
		-- During a power cut the breaker only resets; cabinDark (shoal calm) stays as it was.
		if not (cabinScares and cabinScares:resetBreaker(s)) then
			s.cabinDark = not s.cabinDark
			Dive.warn(s,s.cabinDark and "Cabin lights off." or "Cabin lights on.",2)
		end
	elseif thrusterSide then
		refreshThrusterRepair(s)
		local role=Tandem.role(s,thrusterSide)
		if not role or not prompt then return end
		local part=if prompt.Parent:IsA("Attachment") then prompt.Parent else prompt:FindFirstAncestorWhichIsA("BasePart")
		if not nearNozzle(p,m,part) then return end
		if role=="Brace" then
			local repair=s.thrusterRepair
			if repair.holder==p then
				releaseThrusterBrace(m)
				repair.holder=nil
				notice(p,"Stabilizer released.")
			elseif not repair.holder and Exterior.brace(m) then
				m.thrusterBrace=part
				local root=m.swim.root
				local target=if part:IsA("Attachment") then part.WorldPosition else part.Position
				if (target-root.Position).Magnitude>.2 then root.CFrame=CFrame.lookAt(root.Position,target) end
				local human=p.Character:FindFirstChildOfClass("Humanoid")
				if human then human:UnequipTools() end
				root:SetAttribute("DiveBracing",(target-root.Position).Magnitude)
				repair.holder=p
				notice(p,"Stabilizer held. Keep it braced while your teammate calibrates.")
			end
		else
			if not Tandem.canCalibrate(s,p) then
				notice(p,"A teammate needs to hold the stabilizer on the opposite nozzle.")
				return
			end
			if not Exterior.brace(m) then return end
			m.repairPart=part
			m.breachRepair=Breach.newChallenge(s.difficulty,thrusterSide,"Thruster")
			if m.trait=="Welder" then m.breachRepair.window*=1.25 end
		end
	elseif action == "Engine" and not s.engine and cabinScares and cabinScares:driveLocked(s) then
		notice(p,"The drive is still too hot to restart.")
		return
	elseif action == "Engine" and s.fault > 0 then
		notice(p,"The drive is seized. Repair the thruster outside first.")
		return
	elseif action == "Engine" then
		s.engine = not s.engine
		Dive.warn(s,s.engine and "Propulsion restored." or "Propulsion offline.",2)
	elseif action == "SecurityIntercom" and intercom then
		intercom:answer()
	elseif action == "Light" or action == "Camera" then
		if action=="Camera" and s.systemsOffline then return end
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if not root then return end
		local hold=Instance.new("WeldConstraint")
		hold.Name,hold.Part0,hold.Part1="DiveOpticsHold",site.HullMotion,root
		hold.Parent=root
		m.opticsMode,m.opticsHold=action,hold
	elseif string.match(action, "^Repair[1-3]$") then
		local section = tonumber(action:sub(-1))
		if not s.cracks[section] or s.breaches[section]>0 then return end
		s.cracks[section] = false
		m.repaired=true
		s.hull = math.min(100, s.hull+5)
		Dive.warn(s,"Section 0"..section.." sealed.",2.5)
	elseif action == "Extinguisher" then
		local character,backpack=p.Character,p:FindFirstChildOfClass("Backpack")
		local human=character and character:FindFirstChildOfClass("Humanoid")
		if not human or not backpack then return end
		if not m.extinguisher or not m.extinguisher.Parent then
			local tool=Extinguisher.makeTool()
			m.extinguisher=tool
			tool.Parent=backpack
		end
		m.charges=m.capacity
		human:EquipTool(m.extinguisher)
		notice(p,"Extinguisher equipped. Get close to the boarder and discharge foam.")
	elseif action == "Airlock" then
		local slot=Exterior.availableTether(members)
		if not slot then notice(p,"Both EVA tethers are in use.") return end
		local human=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if human then human:UnequipTools() end
		tether(p,m,slot)
		if m.outside and s.incident and s.incident.kind=="Bell" and not s.incident.done then
			s.incident.returned=false
			if medical then medical:outfitDiver(p) end
		end
	elseif cleanIndex then
		if s.artifactCarrier == p then return end
		Exterior.beginClean(p,m,s,cleanIndex)
	elseif action == "Return" then
		releaseTether(p,m)
		local boarded=relocate(p,"InsideLockSpawn")
		if boarded and s.depth>=1000 then m.evaReturn=true end
		local event=s.incident
		if boarded and event and event.kind=="Bell" and not event.done and event.cores==2 and s.elapsed<event.ends then
			event.banked=true
			-- Credit a last-frame latch before the next simulation tick.
			event.returned=true
			for _,other in members do
				if other.alive and other.outside then event.returned=false break end
			end
		end
		if boarded and s.artifactCarrier == p and Dive.reboard(s) then
			s.artifactCarrier = nil
		end
	elseif seal then
		if not World.releaseSeal(s,m,p,prompt,seal) then return end
	elseif action == "Artifact" then
		if not World.atRelic(m,p,prompt) or not Dive.pickup(s) then return end
		s.artifactCarrier=p
		if intercom then intercom:pickup() end
	elseif action == "Sonar" then
		if s.systemsOffline or s.knockbackSonar then return end
		s.sonarOn = not s.sonarOn
		s.echoes = nil
		s.nextPing = 0
	elseif action == "KnockbackBreaker" and knockback then
		local kind=knockback:breaker(s)
		if not kind then return end
		knockbackRig:cue(kind)
	else
		return
	end
	sync(s)
end

local function updateCrawler(s)
	if not s.boarded then return end
	if s.victim then
		local p,m=s.victim,members[s.victim]
		local grab=m and m.grab
		if not grab or not grab.root.Parent then
			if m then releaseGrab(p,m,s) end
			s.victim,s.crawlerGrip=nil,nil
			return
		end
		if grab.fatal or s.elapsed<grab.deadline then return end
		grab.fatal=true
		cue(p,"WormDeath",cueDuration.WormDeath,s.crawlerSection)
		task.delay(cueDuration.WormDeath+.15,function()
			if active~=s or settling or members[p]~=m or m.grab~=grab then return end
			releaseGrab(p,m,s)
			s.crawler,s.boarded=0,false
			down(p,"The worm creature overwhelmed the crew member.")
		end)
		return
	end
	if s.crawler<.57 or (s.crawlerBoardAt and s.elapsed-s.crawlerBoardAt<1.25) then return end
	local outlet=site.Stations["Section"..s.crawlerSection]["Spray point"]
	local victim,distance,root,humanoid=nil,13,nil,nil
	for p,m in members do
		local c=p.Character
		local r=c and c:FindFirstChild("HumanoidRootPart")
		local h=c and c:FindFirstChildOfClass("Humanoid")
		if m.alive and not m.intakeId and not m.outside and not m.emerging and r and h and h.Health>0 then
			local d=(r.Position-outlet.Position).Magnitude
			if d<distance then victim,distance,root,humanoid=p,d,r,h end
		end
	end
	if not victim then return end
	local m=members[victim]
	if medical then medical:wake(victim,true) end
	stopPatch(s,victim,m)
	closeOptics(m)
	local toward=Vector3.new(outlet.Position.X-root.Position.X,0,outlet.Position.Z-root.Position.Z)
	local direction=if toward.Magnitude>.2 then toward.Unit else Vector3.zAxis
	local spot=Vector3.new(root.Position.X,outlet.Position.Y+1.7,root.Position.Z)+direction*2.35
	local face=Vector3.new(root.Position.X,spot.Y,root.Position.Z)
	if (face-spot).Magnitude<.2 then face=spot+Vector3.zAxis end
	local duration=if s.crewCount==1 then 4.2 else 13
	local weld=Instance.new("WeldConstraint")
	weld.Name,weld.Part0,weld.Part1="CrawlerGrip",site.HullMotion,root
	weld.Parent=root
	m.grab={weld=weld,root=root,humanoid=humanoid,speed=humanoid.WalkSpeed,autoRotate=humanoid.AutoRotate,
		deadline=s.elapsed+duration}
	humanoid.WalkSpeed,humanoid.AutoRotate=0,false
	s.victim,s.crawlerGrip=victim,CFrame.lookAt(spot,face)
	Dive.warn(s,"Crew member restrained. Use the extinguisher in section 0"..s.crawlerSection..".",duration)
	cue(victim,"WormGrab",duration+1,s.crawlerSection,spot)
end

local function usePrompt(prompt,p)
	local action = validPrompt(p,prompt)
	if action=="Airlock" and active.surfaceOpen then
		beginRescueScene(p,members[p],active)
		finishSurfaceBoarding(active)
		return
	end
	if action then interact(p,action,prompt) end
end
Prompts.PromptTriggered:Connect(usePrompt)
World.bindOpticsClick(usePrompt)
Prompts.PromptButtonHoldBegan:Connect(function(prompt,p)
	local action = validPrompt(p,prompt)
	if not action or not action:match("^Repair") or members[p].trait ~= "Welder" then return end
	local token = {}
	held[p] = token
	task.delay(prompt.HoldDuration * 0.55,function()
		if held[p] == token and validPrompt(p,prompt) == action then interact(p,action) end
	end)
end)
Prompts.PromptButtonHoldEnded:Connect(function(_,p) held[p] = nil end)

local function handleCrew(s,dt)
	refreshThrusterRepair(s)
	s.squidTarget=nil
	for p,m in members do
		if not m.alive or m.intakeId then continue end
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local human=m.kit=="Trauma" and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		local effect,shared=Career.trigger(s,m,human)
		if effect then
			for _,recipient in members do
				if recipient.alive and (shared or recipient==m) then
					recipient.kitEvent={text=effect,at=s.elapsed}
				end
			end
		end
		local repair=m.breachRepair
		if repair and (not atRepair(p,m,s,repair) or Breach.hasExpired(repair,workspace:GetServerTimeNow())) then
			stopPatch(s,p,m)
			notice(p,if repair.kind=="Thruster" then "Thruster calibration interrupted. Try again at the nozzle."
				else "Patch was interrupted. Try again with the same plank.")
		end
		if m.opticsMode and not atOptics(m,root) then closeOptics(m) end
		if m.outside then
			Exterior.tick(p,m,s,dt)
			m.oxygen -= dt
			if m.oxygen <= 0 then down(p,"The diver exhausted their oxygen.")
			elseif root and not s.jellyBloom then
				s.squidTarget=root.Position
				local actors=site.Contacts
				local anglerNear=s.shark>0.82 and World.predatorNear(actors.Leviathan,root.Position,22)
				local squidNear=s.squid>0.86 and World.predatorNear(actors.GiantSquid,root.Position,18)
				if anglerNear or squidNear then down(p,"A nearby predator took the exposed diver.") end
			end
		elseif root and root.Position.Y < site.CageSpawn.Position.Y-11 then
			relocate(p,"CageSpawn")
		end
		if active ~= s then return end
	end
end

local function configureCharacter(p, character)
	local humanoid = character:WaitForChild("Humanoid",10)
	local root = character:WaitForChild("HumanoidRootPart",10)
	if not root or not humanoid or character ~= p.Character then return end
	local function group(item)
		if item:IsA("BasePart") then item.CollisionGroup = "DiveCrew" end
	end
	for _,item in character:GetDescendants() do group(item) end
	character.DescendantAdded:Connect(group)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping,false)
	p.CameraMode = Enum.CameraMode.LockFirstPerson
	local m = members[p]
	if m then closeOptics(m) end
	if m and m.intakeId then
		takeBerth(p,m)
	else
		local spot = m and m.alive and (m.outside and "OutsideSpawn" or "CageSpawn") or "LobbySpawn"
		relocate(p, spot, if spot == "CageSpawn" then m.berthOffset else nil)
	end
	humanoid.Died:Connect(function() down(p,"A crew member was lost under pressure.") end)	humanoid.HealthChanged:Connect(function(health)
		if health<=0 and character==p.Character and members[p] and members[p].outside then
			down(p,"A crew member was lost under pressure.")
		end
	end)
end
pcall(function() PhysicsService:RegisterCollisionGroup("DiveCrew") end)
PhysicsService:CollisionGroupSetCollidable("DiveCrew","DiveCrew",false)
local function joined(p)
	p.CharacterAdded:Connect(function(character) configureCharacter(p,character) end)
	if p.Character then task.spawn(configureCharacter,p,p.Character) end
end
Players.PlayerAdded:Connect(joined)
for _,p in Players:GetPlayers() do joined(p) end

Players.PlayerRemoving:Connect(function(p)
	if medical then medical:remove(p) end
	local m,s = members[p],active
	if m then
		closeOptics(m)
		releaseBerth(m)
		if s then dropArtifact(s,p) end
		if s then stopPatch(s,p,m) end
		if s then releaseGrab(p,m,s) end
		releaseTether(p,m)
		clearExtinguisher(m)
		members[p] = nil
		if s and not settling and recalculate(s) == 0 then
			Dive.endRun(s,false,"The last crew member left the cage.")
			settle(s)
		end
	end
	receipts[p], throttles[p], held[p] = nil,nil,nil
end)

World.update(sceneIdle)
Lobby.init({start=start, isBusy=function() return active ~= nil or settling == true end})
net.Input.OnServerEvent:Connect(function(p, action, arg)
	if typeof(action) ~= "string" or #action > 48 then return end
	local now = os.clock()
	local rate = throttles[p]
	if not rate or now - rate.at > 1 then rate = {at=now,count=0} throttles[p]=rate end
	rate.count += 1
	if rate.count > 16 then return end
	if action=="IntercomPreviewReady" and RunService:IsStudio() then
		Intercom.previewReady(p)
		return
	end
	if action=="CloseFieldGuide" then
		if typeof(arg)=="number" then GuideStation.close(p,arg) end
		return
	end
	if action=="WakeBunk" then
		if medical then medical:wake(p,true) end
		return
	end
	local m=members[p]
	if m and m.intakeId then
		if action=="Sync" then
			sendSnapshot(p,m,active)
		elseif not settling and arg==m.intakeId and m.berth and m.berth.Parent then
			if action=="IntakeStarted" and not m.intakeStarted then
				m.intakeStarted=now
			elseif action=="IntakeFinished" and m.intakeStarted then
				m.intakeFinished=true
			elseif action=="IntakeSkip" and m.intakeStarted and not m.skipIntake then
				m.skipIntake=true
				for player,member in members do
					if member.intakeId and player.Parent==Players then sendSnapshot(player,member,active) end
				end
			end
		end
		return
	end
	if action=="Guide" then
		if typeof(arg)=="boolean" then Lobby.guide(p,arg) end
		return
	end
	if action=="SprayCrawler" then discharge(p,arg) return end
	if action=="BreachHit" or action=="BreachCancel" then
		local s,m=active,members[p]
		local repair=m and m.breachRepair
		if not s or settling or not repair or not m.alive or m.grab then return end
		local thruster=repair.kind=="Thruster"
		if thruster then refreshThrusterRepair(s) end
		local result=if action=="BreachCancel" then "Cancel" elseif not atRepair(p,m,s,repair) then "Miss"
			else Breach.hit(repair,arg,workspace:GetServerTimeNow(),p:GetNetworkPing())
		if result=="Complete" then
			if thruster then
				local helper=s.thrusterRepair and s.thrusterRepair.holder
				if Dive.repairThruster(s,repair.section) then
					m.repaired=true
					if helper and members[helper] then members[helper].repaired=true end
					notice(p,"Thruster repaired. Restart propulsion in the drive hall.")
				end
			elseif m.planks>0 and Dive.patchBreach(s,repair.section) then
				m.repaired=true
				m.planks-=1
				notice(p,if s.systemsOffline then "Plank fitted. Other leaks are still open." else "Hull sealed. Sonar and cameras are available.")
			end
			stopPatch(s,p,m)
		elseif result=="Miss" or result=="Cancel" then
			stopPatch(s,p,m)
			notice(p,if thruster then (if result=="Miss" then "Timing missed. Try the thruster again." else "Calibration cancelled.")
				elseif result=="Miss" then "Timing missed. Your plank is still available." else "Patch cancelled.")
		elseif result~="Hit" then return end
		sync(s)
		return
	end
	if m and active and not settling and action=="CloseOptics" then
		closeOptics(m)
		sendSnapshot(p,m,active)
	elseif action=="AimSearchlight" then
		local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if not m or not active or settling or not m.alive or m.outside or m.grab or m.breachRepair
			or m.opticsMode~="Light" or not atOptics(m,root) then return end
		if arg==false then
			active.light=false
		elseif typeof(arg)=="number" and arg>=1 and arg<=4 and arg%1==0 and active.battery>0 then
			active.aim,active.light=arg,true
		else
			return
		end
		sync(active)
	elseif members[p] and active and not settling and Exterior.input(p,members[p],active,action,arg) then
		if action~="SwimMove" then sync(active) end
	elseif action == "Sync" and members[p] and active then
		sendSnapshot(p,members[p],active)
	elseif action == "DismissResults" and not members[p] then
		receipts[p]=nil
		Lobby.input(p,"Sync")
	elseif receipts[p] then
		feed:FireClient(p,"Results",receipts[p])
	elseif not members[p] then
		Lobby.input(p,action,arg)
	end
end)

-- Use current EVA and cabin state before the directors run, including on
-- the very tick that someone exits or the last cabin threat is removed.
local function occupied(s)
	local c=cabinScares
	s.occupied=not not ((c and (c.bunk or c.stalker or c.blackout or c.overheat))
		or (parasite and parasite.isBusy and parasite:isBusy()))
	return Dive.trackThreats(s)
end

local accumulator = 0
local function updateBoarding(s)
	local now=os.clock()
	local votes,needed=intakeVotes()
	local skipped=votes>=needed
	local waiting=false
	local ready=false
	for _,m in members do
		if m.intakeId then
			if m.intakeFinished and now-m.intakeStarted>=OPENING_SECONDS then
				ready=true
			else
				waiting=true
			end
		end
	end
	s.firstAwake=if ready then s.firstAwake or now else nil
	-- If one device hangs during the transfer, let its crewmates depart.
	-- The late player keeps their own berth and receives the entire scene.
	if not skipped and s.boarding and waiting and (not s.firstAwake or now-s.firstAwake<CREW_GRACE_SECONDS) then return end
	s.boarding=false
	s.pendingIntakes=waiting and not skipped
	for p,m in members do
		if m.intakeId and (skipped or (m.intakeFinished and now-m.intakeStarted>=OPENING_SECONDS)) then
			m.intakeId=nil
			releaseBerth(m)
			sendSnapshot(p,m,s)
		end
	end
end

local function carryCrew(delta)
	if active.crawlerGrip and delta.Y~=0 then active.crawlerGrip += delta end
	for p,m in members do
		if not m.alive then continue end
		if m.outside then
			Exterior.followShip(m,delta)
		end
	end
end
RunService.Heartbeat:Connect(function(dt)
	local s = active
	if not s or settling then accumulator=0 return end
	if s.boarding or s.pendingIntakes then
		local waking=s.boarding
		updateBoarding(s)
		if s.boarding then accumulator=0 return end
		if waking and intercom then intercom:wake() end
	end
	carryCrew(World.travel(math.min(0.5,dt)))
	if knockbackRig then knockbackRig:move() end
	if salvage and s.incident then salvage:swim(s,members,dt) end
	if not s.incident and not s.jellyBloom and not s.knockbackActive and parasite and medical then
		parasite:step(math.min(dt,.1),s.depth,exposed,living,function(p) medical:wound(p) end,holdEmerging)
		if active~=s or settling then return end
	end
	accumulator += math.min(0.5,dt)
	if accumulator < 0.25 then return end
	local step = accumulator
	accumulator = 0
	s.crewExposed=false
	s.ableCrew=0
	for _,m in members do
		if m.alive and m.outside then s.crewExposed=true end
		if m.alive and not m.intakeId and not m.grab and not m.emerging then s.ableCrew+=1 end
	end
	local busy=occupied(s)
	if jellyBloom and (s.jellyBloom or not busy) then jellyBloom:update(s,parasite) end
	busy=occupied(s)
	local c=cabinScares
	if c and (c.bunk or c.stalker or c.blackout or c.overheat or (not busy and not s.crewExposed)) then
		c:update(s)
	end
	busy=occupied(s)
	if knockback and (s.knockbackActive or (not busy and not s.crewExposed)) then
		local kind=knockback:update(s,parasite)
		if kind then
			knockbackRig:cue(kind)
			if kind=="Clear" then s.knockbackHeard=nil end
		elseif not s.knockbackActive then
			s.knockbackHeard=nil
		end
		if kind=="FirstRam" or kind=="Ram" then Dive.knockbackRam(s,kind=="FirstRam") end
	end
	occupied(s)
	if pressureRig then pressureRig:update(s,members,cabinScares,parasite) end
	if s.incident and s.incident.kind=="Bell" then s.bellStarted=true end
	if salvage then salvage:update(s,members) end
	s.patrolSquidSide = World.squidBearing()
	Dive.step(s,step)
	if Dive.resolveSeal(s) then World.discharge(s,members) end
	if intercom then intercom:update(s) end
	if s.phase == "Results" then settle(s) return end
	World.setDepth(s.depth)
	if not s.jellyBloom then updateCrawler(s) end
	handleCrew(s,step)
	if active == s then sync(s) end
end)
