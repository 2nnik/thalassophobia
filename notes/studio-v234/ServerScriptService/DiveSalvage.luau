-- Starboard recovery expedition and the Kestrel's shared pulse array.
local Dive=require(script.Parent:WaitForChild("DiveSimulation"))
local Incidents=require(script.Parent:WaitForChild("DiveIncidents"))
local TweenService=game:GetService("TweenService")
local Salvage={}
Salvage.__index=Salvage
local v,cf,rot,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local ink,alloy,paint,amber,ice=rgb(13,28,33),rgb(81,113,121),rgb(170,73,24),rgb(255,161,47),rgb(61,255,225)
local danger=rgb(255,65,64)

local function part(parent,name,pose,size,color,glow,shape)
	local p=Instance.new("Part")
	p.Name,p.Size,p.CFrame,p.Color=name,size,pose,color
	p.Anchored,p.CanTouch,p.CanCollide,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.Material=if glow then Enum.Material.Neon else Enum.Material.Metal
	if shape=="oval" then
		local mesh=Instance.new("SpecialMesh")
		mesh.MeshType,mesh.Parent=Enum.MeshType.Sphere,p
	elseif shape=="tube" then p.Shape=Enum.PartType.Cylinder end
	p.Parent=parent
	return p
end

local function prompt(p,action,title,label)
	local q=Instance.new("ProximityPrompt")
	q.Style,q.RequiresLineOfSight=Enum.ProximityPromptStyle.Custom,false
	q.ActionText,q.ObjectText=title,label
	q.HoldDuration,q.MaxActivationDistance=if action=="BellCore" then .55 else .15,7
	q:SetAttribute("Action",action)
	q.Parent=p
	return q
end

local function marker(p,caption,color,offset)
	local g=Instance.new("BillboardGui")
	g.Size,g.StudsOffsetWorldSpace=UDim2.fromOffset(142,24),v(0,offset,0)
	g.MaxDistance,g.LightInfluence,g.Parent=55,0,p
	local t=Instance.new("TextLabel")
	t.Size,t.BackgroundTransparency,t.BorderSizePixel=UDim2.fromScale(1,1),.27,0
	t.Text,t.TextColor3,t.BackgroundColor3=caption,color,ink
	t.Font,t.TextSize,t.Parent=Enum.Font.Code,15,g
	return t
end

local function tone(parent,id,speed,volume)
	local a=Instance.new("Sound")
	a.SoundId,a.Volume,a.PlaybackSpeed="rbxasset://sounds/"..id,volume,speed
	a.RollOffMaxDistance,a.RollOffMinDistance=75,16
	a.Parent=parent
	a.Ended:Once(function() a:Destroy() end)
	game:GetService("Debris"):AddItem(a,7)
	a:Play()
end

local function light(p,color,range)
	local a=Instance.new("PointLight")
	a.Color,a.Range,a.Brightness,a.Parent=color,range,1.6,p
end

function Salvage.new(site,record)
	local self=setmetatable({record=record,hull=site.HullMotion,fish={},cores={},folder=Instance.new("Folder")},Salvage)
	self.folder.Name,self.folder.Parent="Drift salvage",site
	local driver=self.hull
	local function mount(name,at,size,color,lit)
		local p=part(self.folder,name,driver.CFrame*cf(-8.9,-.86,-11.1)*rot(0,math.pi,0)*at,size,color,lit)
		local joint=Instance.new("WeldConstraint")
		joint.Part0,joint.Part1=driver,p
		joint.Parent=p
		p.Massless,p.Anchored=true,false
		return p
	end
	mount("Pulse array",cf(),v(4.1,2.9,.38),alloy)
	local face=mount("Readout",cf(0,.2,-.21),v(3.86,1.98,.09),ink)
	for i=-1,1 do
		mount("Grille",cf(i*1.22,-1,-.21),v(1,.25,.14),ink)
	end
	self.strip=mount("Charge",cf(0,-.71,-.29),v(3.62,.08,.05),ice,true)
	self.switch=prompt(face,"Repulse","Send pulse","Dive lock array")
	self.switch.Enabled=false
	local gui=Instance.new("SurfaceGui")
	gui.CanvasSize,gui.LightInfluence,gui.Parent=Vector2.new(480,240),0,face
	local label=Instance.new("TextLabel")
	label.Size,label.Font,label.TextSize=UDim2.fromScale(1,1),Enum.Font.Code,32
	label.BackgroundTransparency,label.TextColor3,label.Parent=1,ice,gui
	label.Text="PULSE ARRAY\n\nSTANDBY"
	self.label=label
	return self
end

local function bell(self)
	local model=Instance.new("Model")
	model.Name="FD-09 • Drift bell"
	local base=self.hull.CFrame*cf(45,-4,4)*rot(.13,0,-.14)
	local function plate(name,offset,size,color,lit,shape)
		return part(model,name,base*offset,size,color,lit,shape)
	end
	local cap=plate("Glass dome",cf(0,2.3,0),v(10,10,10),rgb(14,65,77),false,"oval")
	plate("Cabin",rot(0,0,math.pi/2),v(7.4,10,10),paint,false,"tube")
	for _,y in {-3.8,-2.9,2.4,3.6} do
		plate("Flange",cf(0,y,0)*rot(0,0,math.pi/2),v(.36,10.65,10.65),alloy,false,"tube")
	end
	for i=1,10 do
		local radial=rot(0,(i+.5)*math.pi/5,0)
		plate("Frame",rot(0,i*math.pi/5,0)*cf(0,0,5.1),v(.35,8,.32),ink)
		plate("Window",radial*cf(0,.4,4.92)*rot(0,math.pi/2,0),v(.38,2.1,2.1),ink,false,"tube")
		plate("Cabin glow",radial*cf(0,.4,5.14)*rot(0,math.pi/2,0),v(.16,1.5,1.5),rgb(50,130,139),true,"tube")
	end
	plate("Lift post",cf(0,7,0),v(.6,2.3,.6),ink)
	local beacon=plate("Distress beacon",cf(0,8,0),v(1.16,1.25,1.16),amber,true,"oval")
	light(beacon,amber,16)
	self.beacon,self.caption=beacon,marker(cap,"FD-09  /  SOS",amber,7.3)
	for i,side in {-1,1} do
		local dock=cf(-3.6,-1.3,side*5.9)
		plate("Rack",dock*cf(0,0,-side*1.9),v(2.5,1.1,4.6),alloy)
		local core=plate("Power core",dock,v(2.25,3.3,2.25),amber,true,"oval")
		light(core,amber,10)
		marker(core,"CORE 0"..i,amber,2.5)
		self.cores[prompt(core,"BellCore","Recover core","FD-09")] = core
	end
	model.Parent=self.folder
	self.bell=model
	tone(beacon,"volume_slider.ogg",.52,.8)
end

local function hunter(self,root,side)
	local model=Instance.new("Model")
	model.Name="Ribbon ray"
	local start=root.Position+v(21,2,side*10)
	local function scale(name,offset,size,color,lit)
		local p=part(model,name,cf(start)*offset,size,color,lit,"oval")
		p.CanQuery=true
		return p
	end
	local joints={}
	local function flex(p,sign,tail)
		table.insert(joints,{part=p,rest=cf(start):ToObjectSpace(p.CFrame),sign=sign,tail=tail})
	end
	local body=scale("Mantle",cf(),v(3.7,2.2,6.6),rgb(37,22,60))
	model.PrimaryPart=body
	for _,sign in {-1,1} do
		flex(scale("Fin",cf(2.35*sign,0,.6)*rot(0,-sign*.48,sign*.15),v(4.2,.48,3.6),rgb(58,27,80)),sign)
		flex(scale("Vein",cf(2.42*sign,.1,-.32)*rot(0,-sign*.48,sign*.15),v(3.7,.25,.48),rgb(225,48,133),true),sign)
		scale("Eye",cf(sign*.78,.38,-2.7),v(.65,.55,.62),danger,true)
	end
	for i=1,4 do
		flex(scale("Tail",cf(0,.24*math.sin(i),2+i*1.2),v(1.15-i*.17,.65-i*.09,2.6),if i==4 then amber else ink,i==4),0,i)
	end
	light(body,danger,9)
	local bar=marker(body,"RAY   3 / 3",danger,1.95)
	model.Parent=self.folder
	tone(body,"impact_water.mp3",.66,.7)
	return {joints=joints,model=model,bar=bar,pos=start,hp=3,side=side,away=0}
end

local function repel(f,now,seconds)
	f.away=now+seconds
	f.bar.Text,f.bar.TextColor3="RETREAT",ice
	tone(f.model.PrimaryPart,"impact_water.mp3",1.3,.6)
end

function Salvage:strike(s,m,kind,target)
	if kind~="Laser" or not m.outside or not self.bell or not target then return false end
	for _,f in self.fish do
		if target:IsDescendantOf(f.model) and s.elapsed>=f.away then
			f.hp-=1
			f.stun=s.elapsed+.7
			f.bar.Text=("RAY   %d / 3"):format(f.hp)
			if f.hp<=0 then repel(f,s.elapsed,8) end
			return true
		end
	end
	return false
end

function Salvage:interact(s,p,m,q)
	local e=s.incident
	local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	if not root or not q or not q.Enabled or not q.Parent or (root.Position-q.Parent.Position).Magnitude>8 then return end
	if q==self.switch and not m.outside and not p.Character:GetAttribute("DiveSleeping") then
		local result
		if self.bell and e and not e.done and s.elapsed>=(self.ready or 0) then
			for _,f in self.fish do
				if s.elapsed>=f.away then repel(f,s.elapsed,7) result="Divers covered" end
			end
			if result then self.record(p,"Ribbon") end
			if Incidents.cover(s) then result="Jaw stalled  +4s" end
			if result then self.ready=s.elapsed+14 end
		elseif s.phase=="Ascent" then
			result=Dive.pulse(s)
		end
		if not result then return end
		self.feedback,self.feedbackUntil=result,s.elapsed+2
		tone(self.strip,"impact_water.mp3",.47,.9)
		local bubble=part(self.folder,"Pulse",self.hull.CFrame*cf(16,0,4),v(1,1,1),ice,true,"oval")
		bubble.Transparency=.64
		TweenService:Create(bubble,TweenInfo.new(.85),{Size=v(118,118,118),Transparency=1}):Play()
		game:GetService("Debris"):AddItem(bubble,1)
	elseif self.cores[q] and e and e.kind=="Bell" and not e.done and m.outside and Incidents.recoverCore(s) then
		self.cores[q]:Destroy()
		self.cores[q]=nil
		if e.rising then
			-- Give the operator one shot at the jaw even if they just covered a ray.
			self.ready=s.elapsed
			self.beacon.Color=danger
			self.beacon.PointLight.Color=danger
			tone(self.beacon,"impact_water.mp3",.45,.92)
		end
		tone(root,"volume_slider.ogg",1.45,.68)
	end
end

function Salvage:clear()
	if self.bell then self.bell:Destroy() self.bell=nil end
	self.beacon,self.caption=nil,nil
	table.clear(self.cores)
	for _,f in self.fish do f.model:Destroy() end
	table.clear(self.fish)
end

-- Swim independently of the quarter-second encounter clock.
function Salvage:swim(s,members,deltaTime)
	local e=s.incident
	if not e or e.kind~="Bell" or e.done then return end
	self.frame=(self.frame or 0)+deltaTime
	if self.frame<.05 then return end
	local dt=math.min(.15,self.frame)
	self.phase=(self.phase or 0)+dt
	self.frame,self.target=0,false
	local divers={}
	for p,m in members do
		local char=p.Character
		local h=char and char:FindFirstChildOfClass("Humanoid")
		local root=char and char:FindFirstChild("HumanoidRootPart")
		if not (m.outside and m.alive and not m.emerging and root and h and h.Health>0) then continue end
		divers[p]=true
		if e.taken or not self.bell then continue end
		local f=self.fish[p]
		if not f then
			f=hunter(self,root,if m.tetherSlot==1 then -1 else 1)
			self.fish[p]=f
			self.record(p,"Ribbon")
		end
		local delta=root.Position-f.pos
		local distance=delta.Magnitude
		local dir=if distance>.01 then delta.Unit else -Vector3.xAxis
		local retreat=s.elapsed<f.away
		if not retreat and f.away>0 then
			f.away,f.hp=0,3
			f.bar.Text,f.bar.TextColor3="RAY   3 / 3",danger
			tone(f.model.PrimaryPart,"impact_water.mp3",.72,.65)
		end
		if not retreat and distance<3.6 and s.elapsed>=(f.stun or 0) then
			h.Health-=math.min(12,math.max(0,h.Health-1))
			repel(f,s.elapsed,5)
			retreat=true
		end
		if not retreat then self.target=true end
		local speed=if retreat then (if distance<27 then -7 else 0) elseif s.elapsed<(f.stun or 0) then -8 else 3.6
		f.pos+=dir*dt*speed
		f.pos=v(math.max(self.hull.Position.X+17,f.pos.X),f.pos.Y,f.pos.Z)
		local pose=CFrame.lookAt(f.pos,f.pos+dir,if math.abs(dir.Y)>.98 then Vector3.zAxis else Vector3.yAxis)
		local phase=self.phase*4+f.side
		local facing=pose*rot(0,if retreat then math.pi else 0,.12*math.sin(phase))
		f.model:PivotTo(facing)
		for _,joint in f.joints do
			if joint.tail then
				local curl=math.sin(phase-joint.tail*.6)*.25*joint.tail
				joint.part.CFrame=facing*cf(curl,0,0)*joint.rest
			else
				joint.part.CFrame=facing*rot(0,0,joint.sign*.23*math.sin(phase))*joint.rest
			end
		end
	end
	for p,f in self.fish do
		if not divers[p] then f.model:Destroy() self.fish[p]=nil end
	end
	-- Count actual tethers, even while an avatar is temporarily unavailable.
	e.returned=e.banked and not next(divers)
	if e.returned then
		for _,m in members do if m.alive and m.outside then e.returned=false break end end
	end
end

function Salvage:update(s,members)
	local e=s.incident
	local active=e and e.kind=="Bell" and not e.done and not e.taken
	if active and not self.bell then
		bell(self)
		self.ready,self.target=s.elapsed,false
	elseif not active and self.bell then
		-- Keep the bell between the closing mandibles through the lunge.
		if e and e.taken and s.elapsed-e.taken<.5 then
			self.caption.Visible=false
			for _,f in self.fish do f.model:Destroy() end
			table.clear(self.fish)
		else
			self:clear()
		end
	end
	local target=false
	if active then
		local rising=e.rising and s.elapsed<e.snapAt
		target=self.target or (rising and not e.covered)
		if rising then
			self.caption.Text=("GET CLEAR   /   %02ds"):format(math.ceil(e.snapAt-s.elapsed))
			self.caption.TextColor3=if e.covered then ice else danger
		end
	elseif s.phase=="Ascent" then
		target=s.shark>0 or s.squid>0 or s.catchup>=.08
	end
	local ready=if active then self.ready else s.pulseReady or 0
	local waitFor=math.max(0,math.ceil(ready-s.elapsed))
	self.switch.Enabled=target and waitFor==0
	local msg=if self.feedbackUntil and s.elapsed<self.feedbackUntil then string.upper(self.feedback)
		elseif waitFor>0 then ("CHARGING  %02ds"):format(waitFor)
		elseif active and e.rising and not e.covered then "HOLD JAW  /  +4s"
		elseif target then "LOCKED  /  PULSE"
		elseif active or s.phase=="Ascent" then "SCANNING" else "STANDBY"
	local text="PULSE ARRAY\n\n"..msg
	if text~=self.label.Text then
		self.label.Text=text
		self.strip.Color=if self.switch.Enabled then amber else ice
		self.label.TextColor3=self.strip.Color
	end
end

function Salvage:destroy()
	self:clear()
	self.folder:Destroy()
end
return Salvage
