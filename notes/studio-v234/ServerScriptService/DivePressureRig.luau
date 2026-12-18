-- Runtime fittings ride the same driver as the automatic bulkheads.
local Incidents=require(script.Parent:WaitForChild("DiveIncidents"))
local Rig={}
Rig.__index=Rig
local cf,v,rgb=CFrame.new,Vector3.new,Color3.fromRGB
local steel,ink,amber,mint=rgb(90,112,113),rgb(12,29,34),rgb(255,126,32),rgb(53,255,200)
local rooms={Bridge="BRIDGE",Mess="CREW MESS",Lock="DIVE LOCK",Drive="DRIVE HALL"}
local order={"Bridge","Lock","Drive"}
local centers={Bridge=-41,Mess=-17,Lock=-3,Drive=29}

local function fixture(self,name,pose,size,color,lit)
	local part=Instance.new("Part")
	part.Name,part.Size,part.Color=name,size,color
	part.Material=if lit then Enum.Material.Neon else Enum.Material.Metal
	part.CanCollide,part.CanTouch,part.CanQuery,part.CastShadow=false,false,false,false
	part.Massless,part.CFrame=true,self.driver.CFrame*pose
	local weld=Instance.new("WeldConstraint")
	weld.Part0,weld.Part1=self.driver,part
	weld.Parent=part
	part.Parent=self.folder
	return part
end

local function display(part,face)
	local gui=Instance.new("SurfaceGui")
	gui.Face,gui.CanvasSize,gui.LightInfluence=face,Vector2.new(700,100),0
	gui.Parent=part
	local text=Instance.new("TextLabel")
	text.Size,text.BackgroundColor3=UDim2.fromScale(1,1),ink
	text.Font,text.TextSize,text.BorderSizePixel=Enum.Font.Code,37,0
	text.TextColor3,text.Parent=mint,gui
	return text
end

local function sound(part,id,volume,speed,range)
	local s=Instance.new("Sound")
	s.SoundId,s.Volume,s.PlaybackSpeed="rbxasset://sounds/"..id,volume,speed
	s.RollOffMaxDistance,s.RollOffMinDistance=range,range*.32
	s.Parent=part
	return s
end

local function lamp(part,range)
	local light=Instance.new("PointLight")
	light.Range,light.Shadows,light.Brightness,light.Parent=range,false,0,part
	return light
end

local function valve(self,name,pose)
	local plate=fixture(self,name,pose,v(2.5,3.1,.26),ink)
	local label=display(fixture(self,"Line ID",pose*cf(0,1.22,-.15),v(2.38,.37,.06),ink),Enum.NormalId.Front)
	local axis=pose*cf(0,-.19,-.45)
	local hub=fixture(self,"Hub",axis*CFrame.Angles(0,math.pi/2,0),v(.74,.45,.45),steel)
	hub.Shape=Enum.PartType.Cylinder
	local rim={}
	for i=1,12 do
		local spin=axis*CFrame.Angles(0,0,i*math.pi/6)
		rim[i]=fixture(self,"Wheel",spin*cf(0,.86,-.25),v(.5,.145,.15),rgb(191,64,21))
		if i%3==0 then fixture(self,"Spoke",spin*cf(0,.45,-.21),v(.12,.84,.14),steel) end
	end
	local line=fixture(self,"Status",pose*cf(0,-1.37,-.16),v(2.25,.08,.06),mint,true)
	local steam=Instance.new("ParticleEmitter")
	steam.Enabled,steam.Texture,steam.Rate=false,"rbxasset://textures/particles/smoke_main.dds",13
	steam.Lifetime,steam.Speed,steam.SpreadAngle=NumberRange.new(.65,1.15),NumberRange.new(3,5),Vector2.new(14,14)
	steam.EmissionDirection,steam.LightEmission=Enum.NormalId.Top,.5
	steam.Size=NumberSequence.new(.32,2.5)
	steam.Transparency=NumberSequence.new(.28,1)
	local outlet=Instance.new("Attachment")
	outlet.Position,outlet.Parent=v(.45,.3,0),hub
	steam.Parent=outlet
	local prompt=Instance.new("ProximityPrompt")
	prompt.Style,prompt.RequiresLineOfSight=Enum.ProximityPromptStyle.Custom,true
	prompt.HoldDuration,prompt.MaxActivationDistance=.72,6
	prompt.ActionText,prompt.ObjectText="Vent ballast",rooms[name]
	prompt:SetAttribute("Action","VentBallast")
	prompt.Enabled,prompt.Parent=false,plate
	local hiss=sound(hub,"action_falling.ogg",.55,1.46,23)
	hiss.Looped=true
	self.valves[name]={rim=rim,prompt=prompt,steam=steam,line=line,label=label,light=lamp(line,10),hiss=hiss,
		clunk=sound(plate,"action_jump_land.mp3",.8,.65,28)}
end

function Rig.new(site)
	local self=setmetatable({driver=site.HullMotion,folder=Instance.new("Folder"),valves={},signs={},
		director=Incidents.new()},Rig)
	self.folder.Name,self.folder.Parent="Pressure network",site
	valve(self,"Bridge",cf(3.85,-.83,-33.78))
	valve(self,"Lock",cf(3.85,-.83,-11.22)*CFrame.Angles(0,math.pi,0))
	valve(self,"Drive",cf(-3.85,-.83,18.23)*CFrame.Angles(0,math.pi,0))
	for _,door in { {-2.35,-33},{2.35,-23},{-2.35,-12},{2.35,7},{2.35,17.45} } do
		local x,z=door[1],door[2]
		for _,side in {-1,1} do
			local panel=fixture(self,"Repeater",cf(x,3.9,z+.72*side),v(8.44,2.77,.1),ink)
			local label=display(panel,if side<0 then Enum.NormalId.Front else Enum.NormalId.Back)
			label.Parent.Enabled=false
			label.Parent.CanvasSize=Vector2.new(720,236)
			label.Position,label.Size=UDim2.fromOffset(0,68),UDim2.fromOffset(720,110)
			label.TextSize=37
			local heading=label:Clone()
			heading.Position,heading.Size=UDim2.fromOffset(0,0),UDim2.fromOffset(720,68)
			heading.TextSize,heading.TextColor3,heading.Parent=30,rgb(205,230,225),label.Parent
			local track=Instance.new("Frame")
			track.Position,track.Size=UDim2.fromOffset(36,192),UDim2.fromOffset(648,7)
			track.BackgroundColor3,track.BorderSizePixel,track.Parent=steel,0,label.Parent
			local bar=track:Clone()
			bar.Position,bar.Parent=UDim2.new(),track
			panel.Transparency=1
			local strip=fixture(self,"Threshold",cf(x,-4.78,z+side*1.15),v(6,.06,.36),mint,true)
			strip.Transparency=1
			table.insert(self.signs,{bar=bar,heading=heading,label=label,panel=panel,strip=strip,light=lamp(panel,13),z=z,side=side})
		end
	end
	local speaker=fixture(self,"Hull transducer",cf(0,5,0),Vector3.one,ink)
	speaker.Transparency=1
	self.tick=sound(speaker,"volume_slider.ogg",.47,.6,125)
	self.swell=sound(speaker,"action_falling.ogg",0,.45,130)
	self.swell.Looped=true
	local eq=Instance.new("EqualizerSoundEffect")
	eq.LowGain,eq.MidGain,eq.HighGain,eq.Parent=6,-10,-25,self.swell
	self.rush=sound(speaker,"impact_water.mp3",.82,.44,135)
	self.thud=sound(speaker,"impact_explosion_03.mp3",.68,.51,130)
	self:render(nil,0)
	return self
end

local function targets(e)
	local names={}
	for _,name in order do
		if e.open[name] then table.insert(names,if name=="Lock" then "LOCK" else string.upper(name)) end
	end
	return table.concat(names," + ")
end

function Rig:render(e,now)
	local active=e and not e.done
	local wave=active and e.kind=="Wave"
	local watch=active and e.kind=="Watch"
	local left=if active then math.ceil(e.ends-now) else 0
	local crest=if active then .5+.5*math.sin((now-e.started)*4) else 0
	if active and self.lastSecond~=left and (left<=5 or left%3==0) then
		self.tick.PlaybackSpeed=if watch and e.scanning then .4 elseif wave then .67+(5-math.min(5,left))*.1 else 1.35
		self.tick:Play()
	end
	if active and self.lastStage~=e.stage then
		self.rush.PlaybackSpeed=if watch and e.scanning then .25 else .44
		self.rush:Play()
	end
	if active then
		local build=math.clamp(1-(e.ends-now)/8,0,1)
		self.swell.Volume=.09+.42*build
		self.swell.PlaybackSpeed=.45+.55*build
		if not self.swell.IsPlaying then self.swell:Play() end
	elseif self.swell.IsPlaying then
		self.swell:Stop()
	end
	if self.lastStage and ((wave and e.stage~=self.lastStage) or (e and e.done and (e.kind=="Wave" or e.loss>0))) then
		self.thud:Play()
	elseif self.lastStage and e and e.done then
		self.tick.PlaybackSpeed=1.85
		self.tick:Play()
	end
	self.lastStage,self.lastSecond=if active then e.stage else nil,left
	for name,b in self.valves do
		local open=active and e.open and e.open[name] or false
		if b.prompt.Enabled~=open then
			b.prompt.Enabled,b.steam.Enabled=open,open
			for _,piece in b.rim do
				piece.Material=if open then Enum.Material.Neon else Enum.Material.Metal
				piece.Color=if open then rgb(233,116,30) else rgb(191,64,21)
			end
			if open then b.hiss:Play() else b.hiss:Stop() end
		end
		b.label.Text=if open then "VENT  //  "..rooms[name] else "BALLAST  //  "..rooms[name]
		b.line.Color=if open then amber else mint
		b.label.TextColor3,b.light.Color=b.line.Color,b.line.Color
		b.light.Brightness=if open then 1.4+crest else .085
	end
	for _,board in self.signs do
		board.label.Parent.Enabled=e~=nil
		board.panel.Transparency=if e then 0 else 1
		board.strip.Transparency=if active then .08 else 1
		if not e then board.light.Brightness=0 continue end
		local color,message=mint,"PRESSURE   /   STABLE"
		if e.kind=="Bell" then
			if active then
				color=if e.cores==2 then mint else amber
				if e.rising and not e.taken then
					color=if e.covered then mint else rgb(255,76,53)
					message=("JAW   %02ds  /  %s"):format(math.max(0,math.ceil(e.snapAt-now)),if e.covered then "DIVERS IN" else "PULSE NOW")
				else
					message=if e.cores==2 then ("DIVERS RETURN   %02ds"):format(left)
						else ("AIRLOCK  /  CORES %d OF 2  %02ds"):format(e.cores,left)
				end
			else
				message=if e.returned then ("%s  /  BATTERY +%d"):format(if e.fast then "CLEAN ESCAPE" else "RECOVERED",math.floor(e.reward or 0)) else "BELL LOST  /  HULL HIT"
			end
		elseif watch then
			local inside=Incidents.safe("Pipe",v(0,0,board.z+board.side*2))
			local towards=(12-board.z)*board.side<0
			local route=if e.scanning then "FREEZE" elseif inside then "STAY HERE" elseif towards then "RUN THROUGH" else "TURN BACK"
			color=if e.scanning then rgb(255,49,42) else mint
			message=("%s  /  %s  /  %02ds"):format(route,if e.scanning then "DO NOT MOVE" else "PIPE ROOM",left)
		elseif wave then
			local safe=Incidents.safe(e.room,v(0,0,board.z+board.side*2))
			local towards=(centers[e.room]-board.z)*board.side<0
			local route=if safe then "STAY HERE" elseif towards then "THROUGH" else "TURN BACK"
			color=if safe then mint else amber
			message=("%s  /  %s  /  %02ds"):format(route,rooms[e.room],left)
		elseif active then
			color=amber
			message=("VENT  %s   %02ds"):format(targets(e),left)
		elseif e.loss>0 then
			color,message=amber,("LINE RUPTURE  /  -%d HULL"):format(math.ceil(e.loss))
		end
		board.heading.Text=if e.kind=="Bell" then "DISTRESS   /   DRIFT BELL" elseif watch then (if e.stage==5 then "STILLWATER   /   FINAL CALL" else "STILLWATER   /   SEEK COVER")
			elseif wave then ("PRESSURE SURGE    /    0%d OF 02"):format(e.stage)
			elseif active then "BALLAST   /   OPEN LINES" else "KESTREL   /   SYSTEM CHECK"
		board.bar.Size=UDim2.fromScale(if active then math.clamp((e.ends-now)/(e.ends-e.started),0,1) else 1,1)
		board.bar.BackgroundColor3=color
		board.label.Text,board.label.TextColor3=message,color
		board.strip.Color,board.light.Color=color,color
		board.light.Brightness=if active then .65+.7*crest else .25
	end
end

function Rig:position(p,m)
	if not m.alive or m.outside or m.grab or m.emerging or m.intakeId or m.breachRepair then return end
	local char=p.Character
	local root=char and char:FindFirstChild("HumanoidRootPart")
	local human=char and char:FindFirstChildOfClass("Humanoid")
	if root and human and human.Health>0 then return self.driver.CFrame:PointToObjectSpace(root.Position),human end
end

function Rig:update(s,members,cabin,parasite)
	if not s.incident and (not self.director.schedule[1] or s.depth<self.director.schedule[1].at) then return end
	local aboard={}
	for p,m in members do aboard[p]=self:position(p,m) end
	local old=s.incident
	self.director:update(s,aboard,cabin,parasite,function(p,amount)
		local _,h=self:position(p,members[p])
		if h then h.Health-=math.min(amount,math.max(0,h.Health-1)) end
	end)
	if old or s.incident then self:render(s.incident,s.elapsed) end
end

function Rig:vent(s,p,m,prompt)
	local pos=self:position(p,m)
	if not pos or p.Character:GetAttribute("DiveSleeping") then return end
	for name,b in self.valves do
		if b.prompt==prompt and prompt.Enabled and Incidents.safe(name,pos)
			and (self.driver.CFrame*pos-prompt.Parent.Position).Magnitude<=prompt.MaxActivationDistance+.5
			and Incidents.vent(s,name) then
			b.clunk:Play()
			self:render(s.incident,s.elapsed)
			return
		end
	end
end

function Rig:order(s,p,m)
	local e=s.incident
	if not e or (s.difficulty~="Easy" and s.difficulty~="Normal") then return end
	if e.kind=="Bell" and m.alive then
		if e.done then return {tag="DRIFT BELL",title=if e.fast then "Clean escape" elseif e.returned then "Cores recovered" else "Bell lost",hint="Descent resumes"} end
		if e.rising and not e.taken then
			return {tag=("JAW   %02ds"):format(math.max(0,math.ceil(e.snapAt-s.elapsed))),
				title=if m.outside then "Swim to the airlock!" elseif e.covered then "Pulse landed" else "Fire the pulse array",
				hint=if m.outside then "Beat the bite for bonus power" elseif e.covered then "Divers have four extra seconds" else "Buy the divers four seconds"}
		end
		return {tag=("BELL %d/2   %02ds"):format(e.cores,math.max(0,math.ceil(e.ends-s.elapsed))),
			title=if e.cores==2 then "Bring divers aboard" elseif m.outside then "Recover both amber cores" else "Deploy at the dive lock",
			hint=if m.outside then "Survey laser drives fins away" else "Cover divers at the pulse array"}
	end
	local pos=self:position(p,m)
	if not pos then return end
	if e.done then
		if e.kind=="Watch" then return {tag="STILLWATER",title="The eye has passed",hint="All clear"} end
		return {tag="PRESSURE SYSTEM",title=if e.loss>0 then "Ballast line ruptured" else "Pressure stable",
			hint=if e.loss>0 then ("Hull lost %d points"):format(math.ceil(e.loss)) else "All clear"}
	end
	local left=math.max(0,math.ceil(e.ends-s.elapsed))
	if e.kind=="Watch" then
		local inside=Incidents.safe("Pipe",pos)
		local move=if inside then "Hold in the pipe room" elseif pos.Z<7 then "Run aft to the pipe room" else "Run forward to the pipe room"
		return {tag=("STILLWATER  %02ds"):format(left),title=if e.scanning then "Freeze until green" else move,
			hint=if e.scanning then "Turning to look is safe" elseif e.stage==5 then (if inside then "Stay here until the all clear" else "Final sweep. Get inside!") else "Green means move. Red means freeze."}
	end
	if e.kind=="Wave" then
		local safe=Incidents.safe(e.room,pos)
		local where=if pos.Z<centers[e.room] then "Aft" else "Forward"
		return {tag=("SURGE %d/2   %02ds"):format(e.stage,left),title=if safe then "Hold here until impact" else "Reach "..rooms[e.room],
			hint=if safe then "Stay inside the green thresholds" else where.."  /  Follow the door signs"}
	end
	return {tag=("BALLAST   %02ds"):format(left),title="Vent the amber wheels",hint=targets(e)}
end

function Rig:destroy()
	self.folder:Destroy()
end
return Rig
