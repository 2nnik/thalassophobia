-- Two short, hull-local set pieces. Only the server can start or resolve a
-- pass. Parts are local, non-queryable and cannot obstruct divers or shots.
local Run=game:GetService("RunService")
local v,cf,rot,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local skin,lip,bone=rgb(12,22,31),rgb(87,24,41),rgb(196,215,178)
local ember,blue=rgb(255,73,42),rgb(86,221,255)
local function smooth(t)
	t=math.clamp(t,0,1)
	return t*t*(3-2*t)
end

local function oval(parent,at,size,color,lit)
	local p=Instance.new("Part")
	p.Name,p.Size,p.CFrame,p.Color="Tissue",size,at,color
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.Material=if lit then Enum.Material.Neon else Enum.Material.Slate
	local mesh=Instance.new("SpecialMesh")
	mesh.MeshType,mesh.Parent=Enum.MeshType.Sphere,p
	p.Parent=parent
	return p
end

local function glow(p,color,radius)
	local lamp=Instance.new("PointLight")
	lamp.Range,lamp.Color,lamp.Brightness,lamp.Parent=radius,color,1.7,p
	return lamp
end

local function voice(parent,id,speed,volume)
	local a=Instance.new("Sound")
	a.RollOffMinDistance,a.RollOffMaxDistance=25,145
	a.SoundId,a.Volume,a.PlaybackSpeed,a.Parent="rbxassetid://"..id,volume,speed,parent
	a:Play()
	return a
end

-- A strip of jaw, lateral-line organs and the trailing edge of the eye.
-- The camera stays in the player's hands as the lure sweeps past the glass.
local function flyby(folder,side)
	local body=Instance.new("Model")
	body.Name,body.Parent="Leviathan • flank",folder
	body.PrimaryPart=oval(body,cf(),v(19,24,88),skin)
	oval(body,cf(-9,0,-5),v(2,9,45),rgb(13,3,10))
	for _,sign in {-1,1} do
		oval(body,cf(-9,sign*4,-5),v(2.7,2.6,47),lip)
		for i=-6,6 do
			local h=if i%3==0 then 4.6 else 2.4+math.cos(i*3)*.65
			local z=-5+i*2.8+sign*.65
			oval(body,cf(-10.1,sign*(3.35-h*.34),z)*rot(-sign*.28,0,0),v(.65,h,.84),bone)
		end
	end
	for i=0,8 do
		oval(body,cf(-8+i*.5,1+.7*math.sin(i*.65),20+i*2.3),v(.45,.77,1.4),blue,true)
	end
	oval(body,cf(-8.4,1,16),v(5.2,10,11),rgb(32,49,53))
	local iris=oval(body,cf(-10.6,1,16),v(.83,6.3,6.3),rgb(247,145,54),true)
	oval(body,cf(-10.96,1,16),v(.48,5.3,2.2),skin)
	oval(body,cf(-11.21,2.48,16.6),v(.16,.68,.51),bone,true)
	glow(iris,ember,16)
	local lure=oval(body,cf(-9.2,.1,-34),v(2.5,2.5,2.5),blue,true)
	oval(body,cf(-8.7,5,-32)*rot(.36,0,-.12),v(.45,11,.45),skin)
	glow(lure,blue,24)
	voice(iris,9114628818,.43,.78)
	return function(base,t)
		body:PivotTo(base*cf(28*side,.4*math.sin(t*3),side*(93-t*72))*rot(0,if side==1 then 0 else math.pi,0))
		return t<2.85
	end
end

-- Six independently hinged jaws spiral around the salvage bell. All clients
-- use the same world time and position, including the observer at starboard.
local function gullet(folder)
	local throat=Instance.new("Model")
	throat.Name,throat.Parent="Siphon",folder
	throat.PrimaryPart=oval(throat,cf(),v(27,17,27),skin)
	oval(throat,cf(0,5,0),v(23,10,23),lip)
	local ring=oval(throat,cf(0,7,0),v(18,7.3,18),ember,true)
	oval(throat,cf(0,8,0),v(16,6,16),rgb(17,2,9))
	local lamp=glow(ring,ember,32)
	local cry=voice(ring,9113980319,.45,.64)
	local jaws={}
	for i=1,6 do
		local petal=Instance.new("Model")
		petal.Name,petal.Parent="Mandible",folder
		petal.PrimaryPart=oval(petal,cf(),v(5.8,19,12),skin)
		oval(petal,cf(-2,0,0),v(3,17,9),lip)
		for j=-2,2 do
			local h=6-.55*math.abs(j)
			oval(petal,cf(-3.2,6-.53*j*j,j*1.72)*rot(j*.11,0,.52),v(.91,h,1.17),bone)
		end
		for j=0,2 do
			oval(petal,cf(2.8-j*.25,j*2.1,0),v(.46,.52,6-j*1.5),ember,true)
		end
		jaws[i]=petal
	end
	local flinch,bite,atBite
	return function(base,t,now,signal)
		local age=if signal.snap then now-signal.snap else 0
		if age>2.4 then return false end
		if signal.covered and not flinch then
			flinch=now
			lamp.Color=blue
		end
		local recoil=if flinch then 1-smooth((now-flinch)/1.35) else 0
		if recoil==0 then lamp.Color=ember end
		local progress=smooth(t/math.max(1,signal.deadline-signal.start))
		if signal.snap and not bite then
			bite=true
			atBite=progress
			cry:Stop()
			voice(ring,9125668193,.54,.9)
			voice(ring,9114756916,.42,.8)
		end
		local lunge=smooth(age/.33)
		local shut=smooth((age-.15)/.36)
		local sink=smooth((age-.6)/1.8)
		local height=-34+13*(atBite or progress)-6*recoil
		height=height+(-10-height)*lunge-65*sink
		local pivot=base*cf(45,height,4)*rot(0,.08*t+shut*.28,0)
		throat:PivotTo(pivot)
		lamp.Brightness=1.6+2*progress+2*recoil
		for i,jaw in jaws do
			local spread=.4-.32*progress+.09*math.sin(2.8*t+i)+recoil*.31
			local pitch=spread*(1-shut)-.72*shut
			jaw:PivotTo(pivot*rot(0,i*math.pi/3,0)*cf(10,5,0)*rot(0,0,-pitch)*cf(0,7,0))
		end
		return true
	end
end

return function()
	local scene,connection,kind,signal,start
	local function clear()
		if connection then connection:Disconnect() connection=nil end
		if scene then scene:Destroy() scene=nil end
		kind,signal,start=nil,nil,nil
	end
	local function update(data)
		local incoming=data.undertow
		local mode=if incoming then "Bell" elseif data.passSide and data.passStart and not data.outside then "Pass" else nil
		if not mode then clear() return end
		local stamp=if incoming then incoming.start else data.passStart
		if mode==kind and math.abs(stamp-start)<1 then signal=incoming return end
		clear()
		local site=workspace:FindFirstChild("Thalassa")
		local hull=site and site:FindFirstChild("HullMotion")
		if not hull then return end
		local now=workspace:GetServerTimeNow()
		if incoming and incoming.snap and now-incoming.snap>2.4 then return end
		kind,signal,start=mode,incoming,stamp
		scene=Instance.new("Folder")
		scene.Name="Deep water / "..mode
		local move=if incoming then gullet(scene) else flyby(scene,data.passSide)
		local function tick()
			local clock=workspace:GetServerTimeNow()
			local t=math.max(0,clock-start)
			if not hull.Parent or t>30 or not move(hull.CFrame,t,clock,signal) then clear() end
		end
		tick()
		if scene then
			scene.Parent=workspace
			connection=Run.Heartbeat:Connect(tick)
		end
	end
	return {update=update,reset=clear}
end
