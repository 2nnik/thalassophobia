-- Cabin scares during Descent: a shape behind a drawn bunk curtain, a power cut with eyes at the portholes,
-- a drive overheat, and the Hollow, a stalker that comes out of the vents and hunts the crew aboard.
-- Server-owned parts and sounds; DiveController calls update() each step, resetBreaker() from the Cabin prompt.
local RunService=game:GetService("RunService")
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local TweenService=game:GetService("TweenService")
local Dive=require(script.Parent:WaitForChild("DiveSimulation"))

local Scares={}
Scares.__index=Scares

local BUNK_CHANCE,BLACKOUT_CHANCE,OVERHEAT_CHANCE=.6,.5,.55
local HEAT_TIME,COOL_TIME,STALL_LOCK=45,10,15
local BUNK_WAIT,BLACKOUT_MAX,EYE_GAP=70,75,9
local MIMIC_CHANCE=.45
local KNOCK,CREAK,IMPACT,GROAN="rbxassetid://9117022316","rbxassetid://9116831290","rbxassetid://9125668193","rbxassetid://9113980319"
local threats={"shark","squid","crawler","swarm","shoal","fault"}
-- Hollow: warning time in the vent, hunt length, grab length before a wound, flashlight time to drive it off.
local STALKER_WARN,STALKER_TIME,GRAB_TIME,BURN_TIME=8,45,3,2
-- Players walk 8 and sprint 17 (DiveLocomotion): walking slowly loses ground, a short sprint reaches a lamp.
local STALKER_SPEED,STALKER_DARK_SPEED,LAMP_REACH=9.5,12,6
local GROWL="rbxassetid://9114628818"

local function sound(parent,id,volume,speed)
	local s=Instance.new("Sound")
	s.SoundId,s.Volume,s.PlaybackSpeed,s.RollOffMaxDistance=id,volume,speed or 1,70
	s.Parent=parent
	return s
end
local function part(parent,name,size,cf,color,material)
	local p=Instance.new("Part")
	p.Name,p.Size,p.CFrame,p.Color,p.Material=name,size,cf,color,material
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
	p.Parent=parent
	return p
end

function Scares.new(site,onWound,rng,difficulty)
	local active=difficulty and difficulty~="Easy"
	rng=rng or Random.new()
	local self=setmetatable({site=site,env=site.ShipEnvelope,onWound=onWound,rng=rng,bunkWait=active and 32 or BUNK_WAIT,blackoutMax=active and 48 or BLACKOUT_MAX},Scares)
	-- Depths are picked as fractions of the dive so they scale with the target depth.
	self.bunkAt=if rng:NextNumber()<(active and 0.76 or BUNK_CHANCE) then rng:NextNumber(.15,.5) else nil
	self.blackoutAt=if rng:NextNumber()<(active and 0.7 or BLACKOUT_CHANCE) then rng:NextNumber(.35,.8) else nil
	self.overheatAt=if rng:NextNumber()<(active and 0.72 or OVERHEAT_CHANCE) then rng:NextNumber(.25,.75) else nil
	-- One Hollow per dive; Hard and Nightmare get a second one deeper down.
	self.stalkerAts={rng:NextNumber(.3,.55),rng:NextNumber(.62,.85)}
	self.stalkerCount,self.freeEscape=0,{}
	local net=ReplicatedStorage:FindFirstChild("DiveNet")
	if net then
		local remote=net:FindFirstChild("StalkerLight") or Instance.new("RemoteEvent")
		remote.Name,remote.Parent="StalkerLight",net
		self.lightConnection=remote.OnServerEvent:Connect(function(p,look) self:lightFrom(p,look) end)
	end
	self.heartbeat=RunService.Heartbeat:Connect(function(dt) self:animate(dt) end)
	return self
end

local function quiet(s)
	if s.phase~="Descent" or not s.engine or s.boarded or s.knockbackActive or s.jellyBloom or s.systemsOffline then return false end
	for _,name in threats do if (s[name] or 0)>0 then return false end end
	return true
end

function Scares:update(s)
	local dt=s.elapsed-(self.last or s.elapsed)
	self.last=s.elapsed
	self.s=s
	if self.overheat then self:heat(s,dt) end
	local b,o=self.bunk,self.blackout
	if b and not b.opened and (s.elapsed>=b.leaveAt or s.phase~="Descent") then self:closeBunk("The bunk curtain hangs open. Nothing is there now.") end
	if o and (s.elapsed>=o.endAt or s.phase~="Descent") then self:endBlackout(s,"Backup power restored the cabin lights.") end
	if self.stalker and s.phase~="Descent" then self:endStalker() end
	b,o=self.bunk,self.blackout
	if b and not b.opened and s.elapsed>=b.nextKnock then
		b.knock:Play()
		b.nextKnock=s.elapsed+self.rng:NextNumber(5,9)
	end
	if o and s.elapsed>=o.nextEyes then
		self:eyesPass()
		o.nextEyes=s.elapsed+EYE_GAP
	end
	if self.bunk or self.blackout or self.overheat or self.stalker or not quiet(s) or (s.fault or 0)>0 then return end
	local fraction=s.depth/math.max(1,s.maxDepth or Dive.targetDepth)
	if self.bunkAt and fraction>=self.bunkAt then
		self.bunkAt=nil
		self:startBunk(s)
	elseif self.blackoutAt and fraction>=self.blackoutAt then
		self.blackoutAt=nil
		self:startBlackout(s)
	elseif self.overheatAt and fraction>=self.overheatAt then
		self.overheatAt=nil
		self:startOverheat(s)
	elseif self.stalkerAts[1] and fraction>=self.stalkerAts[1] then
		table.remove(self.stalkerAts,1)
		if self.stalkerCount==0 or s.difficulty=="Hard" or s.difficulty=="Nightmare" then self:startStalker(s) end
	end
end

-- Bunk: one upper bunk's curtain is drawn, something lies under the cover and knocks.
function Scares:startBunk(s)
	local berths=self.site:FindFirstChild("Crew berths",true)
	if not berths then return end
	local side=if self.rng:NextNumber()<.5 then -1 else 1
	local base=self.env.CFrame
	local gathered={}
	for _,c in berths:GetChildren() do
		if c.Name=="Gathered fabric curtain" and math.sign(base:PointToObjectSpace(c.Position).X)==side then
			c.Transparency=1
			table.insert(gathered,c)
		end
	end
	local color=if gathered[1] then gathered[1].Color else Color3.fromRGB(70,74,70)
	local offset=CFrame.new(side*9.9,.4,-29.6)
	local curtain=part(berths,"Drawn bunk curtain",Vector3.new(6.2,2.9,.08),base*offset,color,Enum.Material.Fabric)
	local lumpOffset=CFrame.new(side*9.4,.6,-27.8)
	local lump=part(berths,"Shape under the cover",Vector3.new(3.4,.8,1.5),base*lumpOffset,Color3.fromRGB(88,84,74),Enum.Material.Fabric)
	local prompt=Instance.new("ProximityPrompt")
	prompt.ActionText,prompt.ObjectText,prompt.HoldDuration="Pull curtain","Bunk",.5
	prompt.MaxActivationDistance,prompt.RequiresLineOfSight=7,false
	prompt.Parent=curtain
	self.bunk={curtain=curtain,lump=lump,lumpOffset=lumpOffset,gathered=gathered,offset=offset,leaveAt=s.elapsed+self.bunkWait,nextKnock=s.elapsed+2,
		knock=sound(curtain,KNOCK,.55,.78)}
	prompt.Triggered:Connect(function(p) self:openBunk(p) end)
	sound(curtain,CREAK,.5,1.3):Play()
	Dive.warn(s,"Something is moving in the crew berths.",4)
end

function Scares:openBunk(p)
	local b,s=self.bunk,self.s
	if not b or b.opened or not s then return end
	b.opened=true
	b.curtain:Destroy()
	for _,c in b.gathered do c.Transparency=0 end
	local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	if root and self.rng:NextNumber()<MIMIC_CHANCE then
		b.lump.Color,b.lump.Material=Color3.fromRGB(18,20,22),Enum.Material.SmoothPlastic
		sound(b.lump,IMPACT,1.1,.85):Play()
		local reach=CFrame.lookAt(b.lump.Position:Lerp(root.Position,.6),root.Position)
		TweenService:Create(b.lump,TweenInfo.new(.16),{CFrame=reach,Size=Vector3.new(1.6,2.2,1.6)}):Play()
		task.delay(.18,function()
			if self.onWound then self.onWound(p) end
			Dive.warn(s,"It was in the bunk. It slipped into the vents.",4)
		end)
		task.delay(.8,function() self:closeBunk() end)
	else
		TweenService:Create(b.lump,TweenInfo.new(.4),{Size=Vector3.new(3.4,.25,1.5)}):Play()
		Dive.warn(s,"Only a rolled blanket.",3)
		task.delay(1.5,function() self:closeBunk() end)
	end
end

function Scares:closeBunk(message)
	local b=self.bunk
	if not b then return end
	self.bunk=nil
	if b.curtain.Parent then b.curtain:Destroy() end
	b.lump:Destroy()
	for _,c in b.gathered do c.Transparency=0 end
	if message and self.s then Dive.warn(self.s,message,4) end
end

-- Blackout: the cabin breaker trips; lamps fall nearly dark until someone resets it. Eyes pass the portholes.
function Scares:startBlackout(s)
	s.blackout=true
	self.blackout={endAt=s.elapsed+self.blackoutMax,nextEyes=s.elapsed+3,eyes={},tubes={}}
	-- Neon tubes glow whatever their light does, so they go dull until power returns.
	for _,item in self.site:GetDescendants() do
		if item:IsA("BasePart") and item.Material==Enum.Material.Neon and (item.Name=="Work lamp" or item.Name=="Deck light") then
			item.Material=Enum.Material.SmoothPlastic
			table.insert(self.blackout.tubes,item)
		end
	end
	sound(self.env,CREAK,.9,.7):Play()
	Dive.warn(s,"Power surge. Cabin breaker tripped: reset it at CABIN LIGHTS.",6)
end

function Scares:eyesPass()
	local o=self.blackout
	if not o then return end
	local side=if self.rng:NextNumber()<.5 then -1 else 1
	local holder=Instance.new("Model")
	holder.Name="Porthole eyes"
	holder.Parent=self.site
	local glow=Color3.fromRGB(196,224,140)
	for i=-1,1,2 do
		local eye=part(holder,"Eye",Vector3.new(.8,.8,.8),self.env.CFrame,glow,Enum.Material.Neon)
		eye.Shape=Enum.PartType.Ball
		local light=Instance.new("PointLight")
		light.Color,light.Range,light.Brightness=glow,7,.8
		light.Parent=eye
		eye:SetAttribute("Gap",i*.75)
	end
	sound(holder:FindFirstChild("Eye"),GROAN,.7,.8+self.rng:NextNumber()*.2):Play()
	local fromZ,toZ=if side>0 then -48 else 40,if side>0 then 40 else -48
	table.insert(o.eyes,{model=holder,side=side,from=fromZ,to=toZ,start=os.clock(),time=10})
end

function Scares:animate(dt)
	if self.stalker then self:stepStalker(dt or 0) end
	local env=self.env
	local b=self.bunk
	if b and not b.opened and b.curtain.Parent then
		b.curtain.CFrame=env.CFrame*b.offset*CFrame.Angles(.05*math.sin(os.clock()*2.7),0,0)
		b.lump.CFrame=env.CFrame*b.lumpOffset
	end
	local o=self.blackout
	if not o then return end
	for i=#o.eyes,1,-1 do
		local e=o.eyes[i]
		local t=(os.clock()-e.start)/e.time
		if t>=1 then
			e.model:Destroy()
			table.remove(o.eyes,i)
		else
			local z=e.from+(e.to-e.from)*t
			local y=.4+.5*math.sin(t*math.pi*3)
			for _,eye in e.model:GetChildren() do
				eye.CFrame=env.CFrame*CFrame.new(e.side*16.5,y,z+eye:GetAttribute("Gap"))
			end
		end
	end
end

function Scares:endBlackout(s,message)
	local o=self.blackout
	if not o then return end
	self.blackout=nil
	s.blackout=nil
	for _,e in o.eyes do e.model:Destroy() end
	for _,tube in o.tubes do tube.Material=Enum.Material.Neon end
	if message then Dive.warn(s,message,3) end
end

-- Returns true when the Cabin prompt was used to reset a tripped breaker.
function Scares:resetBreaker(s)
	if not self.blackout then return false end
	self:endBlackout(s,"Breaker reset. Cabin lights restored.")
	return true
end

-- Overheat: the drive heats while it runs. Vent coolant at the red valve, or stop the drive to let it cool.
-- At full heat the drive stalls and the engine console stays locked for a short cool-down.
function Scares:startOverheat(s)
	local hall=self.site:FindFirstChild("Drive hall",true)
	if not hall then return end
	s.overheat=.05
	local valve=part(hall,"Coolant vent valve",Vector3.new(.2,1.4,1.4),self.env.CFrame*CFrame.new(-7.55,-1.6,20.6),Color3.fromRGB(176,38,28),Enum.Material.Metal)
	valve.Shape=Enum.PartType.Cylinder
	valve.Anchored,valve.Massless=false,true
	local weld=Instance.new("WeldConstraint")
	weld.Part0,weld.Part1=self.env,valve
	weld.Parent=valve
	local prompt=Instance.new("ProximityPrompt")
	prompt.ActionText,prompt.ObjectText,prompt.HoldDuration="Vent coolant","Drive",1.2
	prompt.MaxActivationDistance,prompt.RequiresLineOfSight=8,false
	-- The engine lever sits right behind the valve; its own key keeps both prompts usable.
	prompt.Exclusivity,prompt.KeyboardKeyCode,prompt.GamepadKeyCode=Enum.ProximityPromptExclusivity.AlwaysShow,Enum.KeyCode.F,Enum.KeyCode.ButtonY
	prompt.Parent=valve
	prompt.Triggered:Connect(function() if self.s then self:endOverheat(self.s,"Coolant vented. Drive temperature normal.") end end)
	self.overheat={valve=valve,hum=sound(valve,CREAK,.45,.55)}
	self.overheat.hum.Looped=true
	self.overheat.hum:Play()
	Dive.warn(s,"Drive temperature rising. Vent coolant at the red valve in the drive hall.",6)
end

function Scares:heat(s,dt)
	local o=self.overheat
	if s.phase~="Descent" then self:endOverheat(s) return end
	if s.engine then
		s.overheat=math.min(1,s.overheat+dt/HEAT_TIME)
		o.hum.PlaybackSpeed=.55+s.overheat*.6
		if s.overheat>=1 then
			s.engine=false
			self.lockUntil=s.elapsed+STALL_LOCK
			self:endOverheat(s,"The drive overheated and shut down. It needs "..STALL_LOCK.." seconds to cool.")
		elseif s.overheat>=.6 and not o.warned then
			o.warned=true
			Dive.warn(s,"Drive temperature critical. Vent coolant in the drive hall!",5)
		end
	else
		s.overheat-=dt/COOL_TIME
		if s.overheat<=0 then self:endOverheat(s,"The drive has cooled. Restart propulsion at the engine console.") end
	end
end

function Scares:endOverheat(s,message)
	local o=self.overheat
	if not o then return end
	self.overheat=nil
	s.overheat=nil
	o.valve:Destroy()
	if message then Dive.warn(s,message,5) end
end

-- True while a stalled drive is still cooling; the engine console refuses restarts until then.
function Scares:driveLocked(s)
	return self.lockUntil~=nil and s.elapsed<self.lockUntil
end

-- The Hollow. It scrapes in a vent for STALKER_WARN seconds, drops into the cabin and walks at the nearest crew member.
-- It will not step into a lit lamp pool where its target stands, runs faster with the cabin lights off, and flees a flashlight held on it.
-- All positions are kept in ShipEnvelope space so it rides along with the moving hull.
-- Meshes from Projects/Thalassophobia/Models/Hollow (build_hollow.py). Offsets are bounding-box centres; base sits 3.7 above the feet.
-- Arms carry a 4th field, the shoulder, so they swing from there.
local HOLLOW_ART=game:GetService("ServerStorage"):WaitForChild("HollowModel")
local FLIP=CFrame.Angles(0,math.pi,0) -- the importer turns the meshes to face +Z
local BODY={
	{"Torso",nil,CFrame.new(0,-.23,-.543)*FLIP},
	{"Left arm",nil,CFrame.new(-.969,-.184,-.745)*FLIP,Vector3.new(-.82,1.86,-.4)},
	{"Right arm",nil,CFrame.new(.969,-.184,-.745)*FLIP,Vector3.new(.82,1.86,-.4)},
	{"Eye",Vector3.new(.16,.16,.16),CFrame.new(-.13,2.9,-1.3)},
	{"Eye",Vector3.new(.16,.16,.16),CFrame.new(.13,2.9,-1.3)},
}

function Scares:startStalker(s)
	local vents={}
	for _,v in self.site:GetDescendants() do
		if v:IsA("BasePart") and (v.Name=="Vent recess" or v.Name=="Locker breath vent") then table.insert(vents,v) end
	end
	if #vents==0 then return end
	if not self.lamps then
		self.lamps={}
		for _,l in self.site:GetDescendants() do
			if l:IsA("Light") and l.Parent:IsA("BasePart") and l.Parent.Name=="Work lamp" and not l:FindFirstAncestor("Kestrel pressure doors") then
				table.insert(self.lamps,self.env.CFrame:PointToObjectSpace(l.Parent.Position))
			end
		end
	end
	self.stalkerCount+=1
	local vent=vents[self.rng:NextInteger(1,#vents)]
	local scrape=sound(vent,CREAK,.9,.42)
	scrape.Looped=true
	scrape:Play()
	s.stalker=1
	self.stalker={phase="vent",vent=vent,dropAt=os.clock()+STALKER_WARN,scrape=scrape,burn=0,lastLight={},face=Vector3.zAxis}
	Dive.warn(s,"Something is scraping inside the vents.",5)
end

function Scares:crewAboard()
	local crew,env={},self.env.CFrame
	for _,p in Players:GetPlayers() do
		local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if root and h and h.Health>0 then
			local at=env:PointToObjectSpace(root.Position)
			if math.abs(at.X)<21 and at.Y>-8 and at.Y<17 and at.Z>-70 and at.Z<52 then table.insert(crew,{player=p,at=at,humanoid=h}) end
		end
	end
	return crew
end

function Scares:floorUnder(at)
	local st=self.stalker
	local params=RaycastParams.new()
	local skip={st.model}
	for _,p in Players:GetPlayers() do if p.Character then table.insert(skip,p.Character) end end
	params.FilterDescendantsInstances,params.RespectCanCollide=skip,true
	-- at is the body centre, 3.7 above the feet; cast from knee height so it steps over low things but never climbs onto consoles.
	local top=self.env.CFrame:PointToWorldSpace(at+Vector3.new(0,-2.2,0))
	local hit=workspace:Raycast(top,self.env.CFrame:VectorToWorldSpace(Vector3.new(0,-14,0)),params)
	return if hit then self.env.CFrame:PointToObjectSpace(hit.Position).Y+3.7 else at.Y
end

-- True when both points sit in the same lamp's pool of light.
function Scares:samePool(a,b)
	for _,lamp in self.lamps do
		local lit=function(at) return math.abs(lamp.Y-at.Y)<9 and Vector2.new(lamp.X-at.X,lamp.Z-at.Z).Magnitude<LAMP_REACH end
		if lit(a) and lit(b) then return true end
	end
	return false
end

function Scares:dropStalker()
	local st=self.stalker
	st.scrape:Stop()
	local model=Instance.new("Model")
	model.Name="The Hollow"
	st.parts={}
	for _,def in BODY do
		local p
		if def[2] then
			p=part(model,def[1],def[2],self.env.CFrame,Color3.fromRGB(10,11,13),Enum.Material.SmoothPlastic)
		else
			p=HOLLOW_ART[def[1]]:Clone()
			p.CFrame,p.Parent=self.env.CFrame,model
		end
		if def[1]=="Eye" then
			p.Shape,p.Material,p.Color=Enum.PartType.Ball,Enum.Material.Neon,Color3.fromRGB(150,176,132)
		end
		table.insert(st.parts,{p,def[3],def[4]})
		if def[1]=="Torso" then st.torso=p end
	end
	local prompt=Instance.new("ProximityPrompt")
	prompt.ActionText,prompt.ObjectText,prompt.HoldDuration="Pull free","Crewmate",.5
	prompt.MaxActivationDistance,prompt.RequiresLineOfSight,prompt.Enabled=9,false,false
	prompt.Exclusivity=Enum.ProximityPromptExclusivity.AlwaysShow
	prompt.Parent=st.torso
	prompt.Triggered:Connect(function(p)
		local g=self.stalker and self.stalker.grab
		if g and p~=g.player then
			if self.s then Dive.warn(self.s,p.DisplayName.." pulled "..g.player.DisplayName.." free.",3) end
			self:release(true)
		end
	end)
	st.prompt,st.model=prompt,model
	model.Parent=self.site
	-- Drop out of the vent and step clear of the wall, toward the middle of the cabin.
	local ventAt=self.env.CFrame:PointToObjectSpace(st.vent.Position)
	local landing=Vector3.new(math.clamp(ventAt.X*.7,-11,11),ventAt.Y,math.clamp(ventAt.Z,-58,46))
	st.from=ventAt
	st.pos=Vector3.new(landing.X,self:floorUnder(landing),landing.Z)
	st.phase,st.dropT,st.endAt,st.nextBreath="drop",0,os.clock()+STALKER_TIME,os.clock()+2
	sound(st.torso,IMPACT,.9,.6):Play()
	self.site:SetAttribute("StalkerHunting",true)
end

function Scares:grab(target)
	local st=self.stalker
	local h=target.humanoid
	st.grab={player=target.player,humanoid=h,speed=h.WalkSpeed,jump=h.JumpPower,height=h.JumpHeight,ends=os.clock()+GRAB_TIME}
	h.WalkSpeed,h.JumpPower,h.JumpHeight=0,0,0
	st.prompt.Enabled=true
	sound(st.torso,IMPACT,1.1,.8):Play()
	-- Alone aboard, the first grab of the dive is survivable: the player tears free after a moment.
	if #self:crewAboard()<=1 and not self.freeEscape[target.player] then
		self.freeEscape[target.player]=true
		st.grab.free=os.clock()+1.5
	end
	if self.s then Dive.warn(self.s,target.player.DisplayName.." is caught! Pull them free.",4) end
end

function Scares:release(broken)
	local st=self.stalker
	local g=st and st.grab
	if not g then return end
	st.grab=nil
	st.prompt.Enabled=false
	if g.humanoid.Parent then g.humanoid.WalkSpeed,g.humanoid.JumpPower,g.humanoid.JumpHeight=g.speed,g.jump,g.height end
	if broken then
		-- Knocked back and stunned, then it hunts again.
		st.pos-=st.face*4
		st.stunUntil=os.clock()+2.5
		sound(st.torso,GROWL,.7,1.5):Play()
	elseif g.humanoid.Health>0 then
		if g.player:GetAttribute("DiveBleeding") then g.humanoid:TakeDamage(35) elseif self.onWound then self.onWound(g.player) end
		self:retreat("It raked "..g.player.DisplayName.." and slid back into the vents.")
	end
end

function Scares:retreat(message,shriek)
	local st=self.stalker
	if not st or st.phase=="retreat" then return end
	self:release(true)
	if not st.model then self:endStalker(message) return end
	st.phase,st.retreatT,st.message=("retreat"),0,message
	st.prompt.Enabled=false
	if shriek then sound(st.torso,GROWL,1.2,1.9):Play() end
end

-- Flashlight reports from DiveClientDark: the beam must be held (reports under half a second apart), aimed within the
-- 18-degree cone of the client's SpotLight, within its range, and not through a wall.
function Scares:lightFrom(p,look)
	local st=self.stalker
	if not st or (st.phase~="hunt" and st.phase~="drop") or typeof(look)~="Vector3" or look.Magnitude<.5 or look.Magnitude>1.5 then return end
	local now=os.clock()
	local last=st.lastLight[p]
	st.lastLight[p]=now
	if not last or now-last>.5 then return end
	local head=p.Character and p.Character:FindFirstChild("Head")
	if not head then return end
	local params=RaycastParams.new()
	params.FilterDescendantsInstances,params.RespectCanCollide={st.model,p.Character},true
	-- Any of head, chest or legs in the beam and in clear view counts; it often stands half inside a door frame.
	local seen=false
	for _,height in {2.9,1.2,-1.8} do
		local to=self.env.CFrame:PointToWorldSpace(st.pos+Vector3.new(0,height,0))-head.Position
		if to.Magnitude<=34 and look.Unit:Dot(to.Unit)>=math.cos(math.rad(18)) and not workspace:Raycast(head.Position,to,params) then seen=true break end
	end
	if not seen then return end
	st.burn+=now-last
	if st.burn>=BURN_TIME then self:retreat("It shrieked in the light and fled into the vents.",true) end
end

function Scares:stepStalker(dt)
	local st=self.stalker
	local now=os.clock()
	if st.phase=="vent" then
		if now>=st.dropAt then self:dropStalker() end
		return
	end
	local dark=self.s and (self.s.cabinDark or self.s.blackout)
	st.burn=math.max(0,st.burn-dt*.3)
	if st.phase=="drop" then
		st.dropT+=dt/.6
		if st.dropT>=1 then st.phase="hunt" end
	elseif st.phase=="retreat" then
		st.retreatT+=dt/1.1
		if st.retreatT>=1 then self:endStalker(st.message) return end
	else
		local crew=self:crewAboard()
		local g=st.grab
		if g then
			if g.humanoid.Health<=0 or not g.humanoid.Parent then self:release(true)
			elseif g.free and now>=g.free then
				if self.s then Dive.warn(self.s,g.player.DisplayName.." tore free!",3) end
				self:release(true)
			elseif now>=g.ends then self:release(false) end
		else
			local target
			for _,c in crew do
				if not target or (c.at-st.pos).Magnitude<(target.at-st.pos).Magnitude then target=c end
			end
			if not target then
				st.lost=(st.lost or 0)+dt
				if st.lost>5 then self:retreat() end
			else
				st.lost=0
				local flat=Vector3.new(target.at.X-st.pos.X,0,target.at.Z-st.pos.Z)
				local reach=flat.Magnitude
				if reach>.1 then st.face=flat.Unit end
				if reach<2.6 and math.abs(target.at.Y-st.pos.Y)<5 and not (st.stunUntil and now<st.stunUntil) then
					self:grab(target)
				elseif not (st.stunUntil and now<st.stunUntil) then
					local step=st.pos+st.face*math.min(reach,(if dark then STALKER_DARK_SPEED else STALKER_SPEED)*dt)
					step=Vector3.new(math.clamp(step.X,-12,12),st.pos.Y,math.clamp(step.Z,-60,48))
					-- Someone standing in a lit lamp pool is safe: it waits at the edge. Otherwise it crosses light freely.
					if dark or not self:samePool(step,target.at) or self:samePool(st.pos,target.at) then
						st.pos=Vector3.new(step.X,self:floorUnder(step),step.Z)
					end
				end
			end
		end
		if now>=st.nextBreath then
			st.nextBreath=now+self.rng:NextNumber(3.5,6)
			sound(st.torso,GROWL,.45,.42+self.rng:NextNumber()*.1):Play()
		end
		if now>=st.endAt and self.stalker then self:retreat("It slid back into the vents.") end
	end
	if not self.stalker or not st.model then return end
	-- Pose: dropping from the vent, hunting with a slow sway (jittering under the flashlight), or sinking back toward the vent.
	local at=st.pos
	if st.phase=="drop" then at=st.from:Lerp(st.pos,math.min(1,st.dropT))
	elseif st.phase=="retreat" then at=st.pos:Lerp(st.from,st.retreatT) end
	local base=self.env.CFrame*CFrame.lookAt(at,at+st.face)
	local t=now*(if st.grab then 9 else 2.2)
	local shake=st.burn*.12
	for _,entry in st.parts do
		local p,offset,pivot=entry[1],entry[2],entry[3]
		local sway=CFrame.identity
		if pivot then
			-- Swing about the shoulder: arms reach forward (-Z) when grabbing.
			local swing=CFrame.Angles((if st.grab then 1.2 else .15*math.sin(t+(if p.Name=="Left arm" then 0 else 2))),0,0)
			offset=CFrame.new(pivot)*swing*CFrame.new(-pivot)*offset
		end
		p.CFrame=base*CFrame.new(math.noise(t,1)*shake,math.noise(t,2)*shake,0)*offset*sway
	end
end

function Scares:endStalker(message)
	local st=self.stalker
	if not st then return end
	self:release(true)
	self.stalker=nil
	if st.scrape then st.scrape:Destroy() end
	if st.model then st.model:Destroy() end
	self.site:SetAttribute("StalkerHunting",nil)
	if self.s then
		self.s.stalker=nil
		if message then Dive.warn(self.s,message,4) end
	end
end

function Scares:destroy()
	self.heartbeat:Disconnect()
	if self.lightConnection then self.lightConnection:Disconnect() end
	self:endStalker()
	self:closeBunk()
	if self.blackout and self.s then self:endBlackout(self.s) end
	if self.overheat and self.s then self:endOverheat(self.s) end
end

return Scares
