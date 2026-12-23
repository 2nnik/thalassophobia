-- Client presentation for the Pursuer and the two ascent endings.
local Lighting=game:GetService("Lighting")
local RunService=game:GetService("RunService")
local SoundService=game:GetService("SoundService")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Finale={}
-- Test the local voice pack before requesting private Studio playback.
local reviewPath="rbxasset://sounds/KestrelReview133428803360145/"
local reviewReady=false
local function warmVoice(attribute)
	local id=ReplicatedStorage:GetAttribute(attribute)
	if not id then return end
	task.spawn(function()
		local sound=Instance.new("Sound")
		sound.SoundId=id
		pcall(function() game:GetService("ContentProvider"):PreloadAsync({sound}) end)
		sound:Destroy()
	end)
end
if RunService:IsClient() then
	-- Two time-critical lines. Never wait on a download in the rendering loop.
	for _,attribute in {"KestrelOpeningVoice","KestrelSurfaceVoice"} do
		ReplicatedStorage:GetAttributeChangedSignal(attribute):Connect(function() warmVoice(attribute) end)
		warmVoice(attribute)
	end
end
if RunService:IsStudio() and RunService:IsClient() and not ReplicatedStorage:GetAttribute("KestrelOpeningVoice") then
	task.spawn(function()
		local probe=Instance.new("Sound")
		probe.SoundId=reviewPath.."MERCER_WAKE.ogg"
		local ok=pcall(function()
			game:GetService("ContentProvider"):PreloadAsync({probe},function(_,status)
				reviewReady=status==Enum.AssetFetchStatus.Success
			end)
		end)
		probe:Destroy()
		if ok and reviewReady then
			ReplicatedStorage:WaitForChild("DiveNet"):WaitForChild("Input"):FireServer("IntercomPreviewReady")
		end
	end)
end
local V=Vector3.new
local rgb=Color3.fromRGB
local skin=rgb(37,23,35)
local ridge=rgb(82,48,63)
local foam=rgb(175,218,224)
local function smooth(n)
	n=math.clamp(n,0,1)
	return n*n*(3-2*n)
end
local function part(parent,name,size,cf,color,material,shape)
	local p=Instance.new("Part")
	p.Name,p.Size,p.CFrame,p.Color,p.Material=name,size,cf,color,material or Enum.Material.Metal
	p.Shape=shape or Enum.PartType.Block
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
	p.Parent=parent
	return p
end
local function sound(parent,name,id,gain,loop)
	local s=Instance.new("Sound")
	s.Name,s.SoundId,s.Volume,s.Looped=name,id,gain,loop==true
	s.Parent=parent
	return s
end
local function cylinder(p,a,b,d)
	local axis=b-a
	if axis.Magnitude<.001 then
		p.Size,p.CFrame=V(.05,d,d),CFrame.new(a)
		return
	end
	p.Size=V(math.max(.05,axis.Magnitude+d*.37),d,d)
	p.CFrame=CFrame.lookAt((a+b)*.5,b)*CFrame.Angles(0,math.pi/2,0)
end
local function arms(parent,count,steps)
	local result={}
	for i=1,count do
		local limb={}
		for j=1,steps do
			local p=part(parent,"Tendril segment",V(1,1,1),CFrame.identity,skin:Lerp(ridge,j/steps*.5),
				Enum.Material.Slate,Enum.PartType.Cylinder)
			p.Transparency=1
			limb[j]=p
		end
		result[i]=limb
	end
	return result
end
local function shape(limb,curve,radius,alpha)
	local count=#limb
	local prev=curve(0)
	for i,p in limb do
		local t=i/count
		local nextPoint=curve(t)
		cylinder(p,prev,nextPoint,math.max(.17,radius*(1-t*.91)^1.25))
		p.Transparency=alpha or 0
		prev=nextPoint
	end
end

local function suctionCups(parent,count)
	local rings={}
	for i=1,count do
		local rim=part(parent,"Suction cup",V(1,1,1),CFrame.identity,rgb(137,70,76),Enum.Material.Slate,Enum.PartType.Cylinder)
		local core=part(parent,"Sucker well",V(1,1,1),CFrame.identity,rgb(59,27,39),Enum.Material.Slate,Enum.PartType.Cylinder)
		rim.Transparency,core.Transparency=1,1
		rings[i]={rim,core}
	end
	return rings
end

local function showCups(cups,curve,radius,alpha)
	for i,pair in cups do
		local t=.18+.72*(i-1)/#cups
		local axis=(curve(t+.012)-curve(t)).Unit
		local toward=V(0,-.65,1)-axis*axis:Dot(V(0,-.65,1))
		local normal=if toward.Magnitude>.01 then toward.Unit else Vector3.xAxis
		local r=radius*(1-t*.91)^1.25
		local at=curve(t)+normal*(r*.47)
		local cf=CFrame.lookAt(at,at+normal)*CFrame.Angles(0,math.pi/2,0)
		pair[1].CFrame,pair[1].Size,pair[1].Transparency=cf,V(r*.24,r*.69,r*.69),alpha
		pair[2].CFrame,pair[2].Size,pair[2].Transparency=cf*CFrame.new(-r*.15,0,0),V(r*.065,r*.43,r*.43),alpha
	end
end

function Finale.start(world)
	local score=sound(SoundService,"Final ascent score","rbxassetid://107651138576223",0,true)
	local alarm=sound(SoundService,"Final ascent klaxon","rbxassetid://9119661709",0,true)
	local snapshot,visual,limbs
	local levels={.52,.31}
	local sounds={score,alarm}
	local function hide()
		if visual then visual:Destroy();visual,limbs=nil,nil end
	end
	RunService.RenderStepped:Connect(function(dt)
		local panic=snapshot and snapshot.alive~=false and snapshot.ascentPanic
		for i,s in sounds do
			local goal=if panic then levels[i] else 0
			s.Volume+=(goal-s.Volume)*(1-math.exp(-dt*(if panic then 3 else 10)))
			if goal>0 and not s.Playing then s:Play()
			elseif goal==0 and s.Volume<.004 and s.Playing then s:Stop() end
		end
		if not snapshot or snapshot.alive==false or (snapshot.pursuer or 0)<=0 or (snapshot.phase~="Ascent" and snapshot.phase~="Bottom") then
			hide()
			return
		end
		local hull=world and world:FindFirstChild("ShipEnvelope")
		local cam=workspace.CurrentCamera
		if not hull or not cam then return end
		local at=workspace:GetServerTimeNow()
		local charge=snapshot.pursuer
		local center=hull.Position
		local near=(cam.CFrame.Position-center).Magnitude
		if near>175 then hide();return end
		if not visual then
			visual=Instance.new("Folder")
			visual.Name="Local Pursuer tendrils"
			visual.Parent=world
			limbs=arms(visual,7,10)
		end
		for i,limb in limbs do
			local phase=i*1.68
			local sweep=at*(panic and 2.65 or 1.19)+phase
			local reach=smooth((math.sin(sweep)+1)*.5)
			local x=if i%2==0 then 1 else -1
			local z=-28+i*9+6*math.sin(sweep*.49)
			local tip=V(x*(15.8+2*math.cos(sweep)), -15+charge*11+reach*(panic and 15 or 9), z)
			if snapshot.phase=="Bottom" then
				local tether=world:FindFirstChild("TetherAnchor")
				local anchor=tether and tether.Position or center
				tip=anchor-center+V(x*(12+i*.9),-14+charge*13,math.sin(phase)*14)
			end
			local root=tip+V(x*(14+i*3),-41,9*math.cos(phase))
			shape(limb,function(t)
				return center+root:Lerp(tip,t)+V(x*9*math.sin(t*math.pi),4*math.sin(sweep-t*4)*math.sin(t*math.pi),8*math.sin(sweep-t*4)*t)
			end,3.9,math.clamp((near-95)/90,0,.98))
		end
	end)
	return {
		update=function(s) snapshot=s end,
		reset=function() snapshot=nil;hide();for _,s in sounds do s:Stop();s.Volume=0 end end,
	}
end

local function settings(day)
	local old={Ambient=Lighting.Ambient,OutdoorAmbient=Lighting.OutdoorAmbient,
		Brightness=Lighting.Brightness,ClockTime=Lighting.ClockTime,ExposureCompensation=Lighting.ExposureCompensation}
	local atmosphere=Lighting:FindFirstChildOfClass("Atmosphere")
	local fog
	if atmosphere then
		fog={Color=atmosphere.Color,Decay=atmosphere.Decay,Density=atmosphere.Density,Haze=atmosphere.Haze,Glare=atmosphere.Glare}
		atmosphere.Color=day and rgb(174,214,252) or rgb(13,41,52)
		atmosphere.Decay=day and rgb(135,185,235) or rgb(1,11,18)
		atmosphere.Density=day and .14 or .29
		atmosphere.Haze,atmosphere.Glare=day and .4 or 1,day and .14 or 0
	end
	Lighting.ClockTime=day and 13.65 or 0
	Lighting.Brightness=day and 3.25 or .44
	Lighting.ExposureCompensation=day and .33 or -.53
	Lighting.Ambient=day and rgb(167,183,201) or rgb(24,49,61)
	Lighting.OutdoorAmbient=day and rgb(176,191,207) or rgb(19,45,59)
	return function()
		for key,value in old do Lighting[key]=value end
		if atmosphere and fog then for key,value in fog do atmosphere[key]=value end end
	end
end

local function mist(parent,at,tint)
	local p=part(parent,"Spray",V(1,1,1),CFrame.new(at),tint)
	p.Transparency=1
	local e=Instance.new("ParticleEmitter")
	e.Texture="rbxasset://textures/particles/smoke_main.dds"
	e.Enabled=false
	e.Color=ColorSequence.new(tint)
	e.Lifetime,e.Speed=NumberRange.new(.6,1.7),NumberRange.new(13,30)
	e.Size=NumberSequence.new(1.1,4.4)
	e.Transparency=NumberSequence.new(.27,1)
	e.SpreadAngle,e.Acceleration=Vector2.new(45,60),V(0,-18,0)
	e.Parent=p
	return e
end

-- The ship moves in +X. All coordinates below are in the waterline frame,
-- with (0,40,0) on the centre deck weld. Both imported pivots are 125 studs off it.
local CF,rot=CFrame.new,CFrame.Angles
local function ramp(t,a,b)
	return smooth((t-a)/(b-a))
end
local breakAt=14.85
local function voyage(t)
	local approach=math.max(0,1-t/8.4)
	local heel=ramp(t,9.2,11.4)-.65*ramp(t,11.4,13.7)
	return CF(-228*approach^2+2*t-16,.9*math.sin(t*.91)-5*heel,0)
		*rot(.012*math.sin(t*1.1)+.052*heel,0,.005*math.sin(t*.76))
end

local function wreckFrame(t,ship,side)
	local bow=side==1
	local f=math.max(0,t-breakAt)
	local load=ramp(t,11.9,14.8)
	local release=1-math.exp(-f*1.65)
	local parting=ramp(f,0,4.65)
	local sink=ramp(f,if bow then .6 else .1,if bow then 8.5 else 7.3)
	local bend=.043*load+.125*release+.25*parting+(if bow then .12 else .04)*sink
	-- Hinge around the last unbroken deck plate. The keel opens first.
	local heave=-8*load+6*release-(if bow then 97 else 121)*sink
	local twist=if bow then -.22*parting else .31*parting
	return ship*CF(side*(11*release+59*parting),40+heave,side*22*parting)
		*rot(twist,side*.12*parting,side*bend)*CF(0,-40,0)
end

local function shots(t,aspect,reduced)
	local ship=voyage(t)
	local at,aim,fov
	local bob=if reduced then 0 else math.sin(t*1.45)*.16
	local jolt=0
	if t<5.7 then
		-- Lift through the hatch into daylight. The bow steadily eclipses the horizon.
		local rise=ramp(t,0,2.25)
		at=V(363-5*rise,3.18+4.3*rise+bob,90)
		aim=ship:PointToWorldSpace(V(248,28+9*rise,0))
		fov=57-12*rise
	elseif t<9.65 then
		-- Follow the orange pickup into the fairlead. Leave the first breach behind it.
		local reach=ramp(t,5.7,7.88)
		at=V(357,6.5+bob,95)
		-- Interpolate sight lines, not positions, to keep the close-up from whipping.
		local sweep=ramp(t,7.02,7.9)
		aim=at+V(-.97,.22,-.13):Lerp(V(-.82,-.08,-.56),sweep)*(112-101*reach)
		fov=54-9*reach
	elseif t<12.5 then
		-- Hard cut on the cable parting. Look up past the creature at the bridge.
		local u=ramp(t,9.65,12.5)
		at=V(190-23*u,9+5*u,216+18*u)
		aim=ship:PointToWorldSpace(V(66-38*u,49+22*u,17))
		fov=61
		jolt=t-9.65
	elseif t<19.35 then
		-- Hold the full silhouette on screen through both breaks. Widen for tall displays.
		local u=ramp(t,12.5,19.35)
		at=V(54-45*u,65+45*u,(445+40*u)*math.max(1,1.74/aspect))
		aim=V(0,75-26*u,0)
		fov=52
		jolt=t-breakAt
	else
		-- Return to the same collar, now bobbing empty between player and wreck.
		local u=ramp(t,19.35,22.8)
		at=V(349,2.32+bob,97-1.1*u)
		aim=V(342,2.85-1.5*u,92.5)
		fov=56-6*u
	end
	local kick=if reduced or jolt<=0 then 0 else math.exp(-jolt*5.8)
	local view=CFrame.lookAt(at,aim)*rot(.023*kick*math.sin(31*jolt),0,.019*kick*math.sin(19*jolt))
	return view,fov,(aim-at).Magnitude
end

local function surf(folder,origin)
	local water=rgb(22,69,87)
	for x=-1,1 do
		for z=-1,1 do
			local sea=part(folder,"Swell",V(1980,1.2,1980),CF(origin+V(x*1980,-.6,z*1980)),water,Enum.Material.Slate)
			sea.Reflectance=.13
			sea.CastShadow=false
		end
	end
	local rng=Random.new(91)
	local waves={}
	for i=1,105 do
		local close=i<=35
		local x=if close then rng:NextNumber(241,364) else rng:NextNumber(-460,435)
		local z=if close then rng:NextNumber(38,102) else rng:NextNumber(-170,430)
		local scale=if close then .22 else 1
		local crest=i%4==0
		local p=part(folder,"Wind swell",V(rng:NextNumber(16,82),if crest then .36 else 1.45,rng:NextNumber(2,12))*scale,
			CF(origin),if crest then foam else rgb(31,90,107),Enum.Material.SmoothPlastic,Enum.PartType.Ball)
		p.CastShadow=false
		p.Reflectance=if crest then .24 else .07
		waves[i]={p,CF(origin+V(x,0,z))*rot(0,rng:NextNumber(-.52,.04),0),scale,crest}
	end
	local birds={}
	for i=1,7 do
		local wings={}
		for j=1,2 do
			local p=Instance.new("WedgePart")
			p.Size,p.Color,p.Name=V(.66,.17,2.15),rgb(218,223,211),"Gull"
			p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
			p.Parent=folder
			wings[j]=p
		end
		birds[i]=wings
	end
	return function(t)
		for i,w in waves do
			local swell=math.sin(t*1.4+i*2.4)
			w[1].CFrame=w[2]*CF(0,(.12+.19*swell)*w[3],t*1.45*w[3])
			w[1].Transparency=if w[4] then .82-.15*swell else .39-.19*swell
		end
		for i,bird in birds do
			local flee=ramp(t,8.8+i*.11,12+i*.2)
			local a=t*.24+i*.83
			local p=origin+V(240+math.cos(a)*63-170*flee,34+i*3+math.sin(a*4)*3+83*flee,47+math.sin(a)*46)
			local base=CFrame.lookAt(p,p+V(-math.sin(a),0,math.cos(a)))
			for j,sign in {-1,1} do
				bird[j].CFrame=base*rot(0,0,sign*(.17+.43*math.sin(t*(6+i*.25)+i)))*CF(sign*1.02,0,0)*rot(0,-sign*math.pi/2,0)
			end
		end
	end
end

local function deckRig(folder,origin)
	local base=CFrame.lookAt(origin+V(358,0,90),origin+V(329,0,72))
	-- The refit meshes are optional on a streaming client. Clone exterior geometry only.
	local site=workspace:FindFirstChild("Thalassa")
	local hull=site and site:FindFirstChild("Pressure hull • Survey refit")
	local art=hull and hull:FindFirstChild("Kestrel Blender finish")
	local shell=art and art:FindFirstChild("Kestrel shell__ivory",true)
	if shell and shell:IsA("MeshPart") then
		for _,mesh in art:GetDescendants() do
			if mesh:IsA("MeshPart") and mesh.Archivable and (mesh.Name:match("^Kestrel shell__")
				or mesh.Name:match("^Kestrel glass__") or mesh.Name:match("^Kestrel fittings__")) then
				local copy=mesh:Clone()
				copy:ClearAllChildren()
				copy.Anchored,copy.CanCollide,copy.CanQuery,copy.CanTouch=true,false,false,false
				copy.LocalTransparencyModifier=0
				copy.CFrame=base*CF(0,-6,48)*CF(-shell.Position)*mesh.CFrame
				copy.Parent=folder
			end
		end
	end
	local steel,paint,amber=rgb(55,82,85),rgb(169,192,183),rgb(225,128,46)
	local function rail(name,a,b,d,tint)
		local p=part(folder,name,V(1,1,1),base,tint,Enum.Material.Metal,Enum.PartType.Cylinder)
		cylinder(p,base*a,base*b,d)
	end
	part(folder,"Kestrel pressure case",V(17,6,33),base*CF(0,-.9,5),steel,Enum.Material.Metal,Enum.PartType.Ball)
	part(folder,"Non-slip deck",V(12,.34,23),base*CF(0,1.88,4),rgb(29,47,51),Enum.Material.DiamondPlate)
	rail("Escape trunk",V(0,1,5),V(0,2.04,5),4.4,steel)
	-- The recovery collar drops over this fork just past the port railing.
	for _,dx in {-1,1} do
		local foot=V(-4.32+dx*.75,2,-6.72)
		local tip=V(-4.32+dx*.34,4.55,-8.82)
		rail("Fairlead brace",foot,tip,.24,steel)
		rail("Pickup fork",tip,tip+V(0,.58,0),.18,amber)
		rail("Socket",foot,foot+V(0,.38,0),.52,steel)
	end
	rail("Fairlead roller",V(-4.97,4.33,-8.82),V(-3.67,4.33,-8.82),.41,paint)
	for _,sign in {-1,1} do
		for j=-1,2 do
			rail("Stanchion",V(sign*5.8,2,j*6),V(sign*5.8,5,j*6),.17,paint)
		end
		for _,y in {3.3,5} do
			rail("Lifeline",V(sign*5.8,y,-6),V(sign*5.8,y,12),if y==5 then .15 else .06,paint)
			rail("Gate",V(sign*5.8,y,-6),V(sign*1.65,y,-6),.14,paint)
		end
		rail("Guide",V(sign*1.65,2,-6),V(sign*1.65,5,-6),.21,amber)
		part(folder,"Safety paint",V(.14,.02,22),base*CF(sign*4.95,2.06,4),amber)
	end
end

local function plume(folder,name,origin,hot)
	local p=part(folder,name,V(1,1,1),CF(origin),foam)
	p.Transparency=1
	local e=Instance.new("ParticleEmitter")
	e.Texture=if hot then "rbxasset://textures/particles/sparkles_main.dds" else "rbxasset://textures/particles/smoke_main.dds"
	e.Enabled=false
	e.Color=if hot then ColorSequence.new(rgb(255,225,154),rgb(245,75,21)) else ColorSequence.new(foam,rgb(238,252,255))
	e.LightEmission=if hot then 1 else .19
	e.Lifetime=NumberRange.new(.85,1.9)
	e.Speed=NumberRange.new(37,if hot then 99 else 77)
	e.SpreadAngle=Vector2.new(42,48)
	e.Acceleration=V(-6,-65,0)
	e.Rotation,e.RotSpeed=NumberRange.new(-160,160),NumberRange.new(-90,90)
	e.Size=if hot then NumberSequence.new(2,.05) else NumberSequence.new(5,25)
	e.Transparency=NumberSequence.new(if hot then .04 else .33,1)
	e.Parent=p
	return e
end

local function tether(folder,origin)
	local orange=rgb(239,103,34)
	local steel=rgb(60,68,66)
	local line={}
	for i=1,10 do
		line[i]=part(folder,"Hauling line",V(1,1,1),CF(origin),steel,Enum.Material.Metal,Enum.PartType.Cylinder)
	end
	local head=Instance.new("Model")
	head.Name="Recovery collar"
	head.WorldPivot=CF(origin)
	head.Parent=folder
	for i=1,12 do
		local angle=i*math.pi/6
		local stripe=i%3==0
		part(head,"Flotation collar",V(.55,.28,.3),CF(origin)*rot(0,0,angle)*CF(0,.86,0),
			if stripe then rgb(232,230,207) else orange,Enum.Material.Metal)
	end
	part(head,"Latch",V(.62,.46,.38),CF(origin)*CF(0,1,0),steel)
	local beacon=part(head,"Locator",V(.37,.11,.39),CF(origin)*CF(0,1.17,0),rgb(255,184,64),Enum.Material.Neon)
	return function(t,bow)
		local start=bow*V(60,67.75,80)
		-- A slow, isolated flash survives the blackout aboard the carrier.
		beacon.Color=rgb(172,58,19):Lerp(rgb(255,199,89),ramp(math.sin((t-19.8)*3.6),.1,.8))
		local pay=ramp(t,4.3,7.85)
		local taut=ramp(t,7.8,9.58)
		local sever=math.max(0,t-9.65)
		local endAt=start:Lerp(origin+V(348.2,6.5,89),pay)
			+V(0,-5*(1-pay)+14*math.sin(pay*math.pi)+.88*taut,0)
		local snap=ramp(t,9.65,10.89)
		local loose=endAt:Lerp(start-V(0,75,0),snap)+V(0,27*math.sin(snap*math.pi),0)
		local fall=math.min(sever,.71)
		local ring=endAt+V(-7*fall,3*fall-17*fall^2,3*fall)
		local afloat=ramp(sever,.49,.88)
		local float=origin+V(343.2+.36*math.sin(t),.22+.14*math.sin(t*2.9),91.4+.13*sever)
		local pose=CF(ring)*rot(.08+fall*3,1.02,.15*math.sin(t*3)+fall*4)*CF(0,-1.13,0)
		head:PivotTo(pose:Lerp(CF(float)*rot(1.4+.09*math.sin(3*t),0,.58+.12*math.sin(t)),afloat))
		local prev=start
		for i,section in line do
			local u=i/#line
			local point=start:Lerp(loose,u)+V(0,-13*pay*(1-taut)*math.sin(u*math.pi),0)
			cylinder(section,prev,point,.18)
			prev=point
		end
	end
end

-- Each arm winds around the actual hull cross-section, in its own half's moving frame.
-- Feed the tapered tip around the arc before the heavy base takes the load.
local function leviathan(folder,origin)
	local limbs={}
	for i,spec in {
		{2,150,1,7.95,3.26,97,36},
		{1,-178,-1,9.22,3.4,144,41},
		{2,78,-1,9.65,3.15,124,33},
		{1,-48,1,10.12,3.12,98,46},
		{2,217,1,10.85,3.01,81,27},
		{1,-239,1,11.33,2.8,78,31},
	} do
		local body=arms(folder,1,21)[1]
		local cups=suctionCups(folder,9)
		local wash=plume(folder,"Breach spray",origin,false)
		local joints={}
		for j=1,20 do
			local joint=part(folder,"Mantle",V(1,1,1),CF(origin),body[j].Color,Enum.Material.Slate,Enum.PartType.Ball)
			joint.Transparency=1
			joints[j]=joint
		end
		limbs[i]={spec=spec,body=body,cups=cups,wash=wash,joints=joints}
	end
	return function(t,frames)
		for i,limb in limbs do
			local s=limb.spec
			local parent,x,side,onset,duration,peak,girth=frames[s[1]],s[2],s[3],s[4],s[5],s[6],s[7]
			if t<onset then continue end
			local climb=ramp(t,onset,onset+duration)
			local load=ramp(t,onset+duration-.7,14.9)
			local follow=ramp(t,15,20.4)
			local crest=peak-(peak-59)*load+follow*6
			local phase=t*1.84+i
			local function curve(u)
				local k=u*(.04+.96*climb)
				local a=-1.52+k*(4.63+.89*load+.22*math.sin(phase+i)+.23*(i%3))
				local w=1-k
				local y=9+math.sin(a)*(crest-9)+w*math.min(0,math.sin(a))*25
				local z=side*(math.cos(a)*(84-13*load+14*w)+w*6)
				local sweep=side*(19+6*(i%3))*math.sin(k*4.9)+6*math.sin(phase-5*k)*(1-load*.8)
				return parent*V(x+sweep,y,z)
			end
			if not limb.splashed and climb>.27 then
				limb.splashed=true
				local strike=curve(.31/(.04+.96*climb))
				limb.wash.Parent.Position=V(strike.X,origin.Y,strike.Z)
				if climb<.76 then limb.wash:Emit(44) end
			end
			shape(limb.body,curve,girth,0)
			for j,joint in limb.joints do
				local d=girth*(1-j/21*.91)^1.25
				joint.Size=V(d,d,d)
				joint.Position=curve(j/21)
				joint.Transparency=0
			end
			showCups(limb.cups,curve,girth,0)
		end
	end
end

local function wreckage(folder,origin,halves)
	local hot=plume(folder,"Deck flash",origin,true)
	local wash=plume(folder,"White water",origin,false)
	local ash=plume(folder,"Funnel smoke",origin,false)
	ash.Color=ColorSequence.new(rgb(36,37,44),rgb(77,84,85))
	ash.Speed,ash.Acceleration=NumberRange.new(13,28),V(-9,4,-4)
	ash.Lifetime,ash.Size=NumberRange.new(2,4),NumberSequence.new(10,45)
	ash.Transparency=NumberSequence.new(.22,1)
	local strands={}
	for j=1,5 do
		local p=part(folder,"Torn conduit",V(1,1,1),CF(origin),rgb(89,65,46),Enum.Material.Metal,Enum.PartType.Cylinder)
		p.Transparency=1
		strands[j]=p
	end
	local lamps={}
	local debris={}
	local rng=Random.new(117)
	for i,side in {-1,1} do
		local boat=halves[i]
		local base=boat:GetPivot()*CF(-125*side,0,0)
		for j=1,11 do
			local p=part(boat,"Sheared frame",V(rng:NextNumber(5,18),rng:NextNumber(1.2,4),rng:NextNumber(3,7)),
				base*CF(side*2,rng:NextNumber(10,38),j*8-48)*rot(0,rng:NextNumber(-.4,.4),rng:NextNumber(-.7,.7)),
				if j%4==0 then rgb(129,64,38) else rgb(57,60,64),Enum.Material.CorrodedMetal)
			p.Transparency=1
			table.insert(debris,p)
		end
		for j=1,6 do
			local p=part(boat,"Emergency lighting",V(4,.85,.65),base*CF(side*(16+j*27),37.5,52.55),rgb(255,109,41),Enum.Material.Neon)
			table.insert(lamps,p)
		end
	end
	local bridge=halves[1]:GetPivot()*CF(125,0,0)
	for j=-3,3 do
		table.insert(lamps,part(halves[1],"Bridge windows",V(.62,1.52,4.52),bridge*CF(-40.96,82.5,j*5.6),
			rgb(249,207,137),Enum.Material.Neon))
	end
	local shards={}
	for i=1,28 do
		local p=part(folder,"Deck shrapnel",V(rng:NextNumber(2,11),.7,rng:NextNumber(1,4)),CF(origin),
			if i%5==0 then rgb(223,112,52) else rgb(38,51,55),Enum.Material.Metal)
		p.Transparency=1
		shards[i]={p,V(rng:NextNumber(-49,49),rng:NextNumber(27,88),rng:NextNumber(-43,62)),rng:NextNumber(0,.48)}
	end
	local thrown=false
	return function(t,frames)
		local f=t-breakAt
		local fault=frames[2]*V(0,36,38)
		hot.Parent.Position=fault
		ash.Parent.Position=frames[1]*V(-9,39,30)
		wash.Parent.Position=V(fault.X,origin.Y,fault.Z)
		for j,p in lamps do
			p.Transparency=if t<10 then .18 elseif f>1.25 or math.sin(t*15+j*.63)<-.18 then 1 else .04
		end
		if f>=-.52 and f<.48 then hot.Enabled=true;hot.Rate=95 else hot.Enabled=false end
		if f<0 then return end
		if not thrown then
			thrown=true
			if f<.75 then wash:Emit(95);hot:Emit(55) end
			for _,p in debris do p.Transparency=0 end
		end
		-- The last cables bridge the open seam briefly, then tear in succession.
		for j,p in strands do
			local a=frames[1]*V(-2,39-j*2,50-j*3)
			local b=frames[2]*V(2,37-j*2.2,47-j*3)
			local slack=ramp(f,.26+j*.24,.51+j*.24)
			cylinder(p,a,b:Lerp(a+V(2,-21,1),slack),.82)
			p.Transparency=slack
		end
		ash.Enabled=f<3.48
		ash.Rate=8
		wash.Enabled=f<5
		wash.Rate=26
		for i,item in shards do
			local d=f-item[3]
			local y=32+item[2].Y*d-26*d*d
			item[1].Transparency=if d<0 or y<0 then 1 else 0
			if d>=0 and y>=0 then
				item[1].CFrame=CF(origin+V(13+item[2].X*d,y,i%8*11-38+item[2].Z*d))*rot(d*3,i+d*5,d*1.8)
			end
		end
	end
end

function Finale.rescue(folder)
	local cleanup=settings(true)
	local origin=V(8200,2430,9300)
	local function build(parent,name,x,y,z,w,h,l,tint,mat,shape)
		return part(parent,name,V(w,h,l),CFrame.new(origin+V(x,y,z)),tint,mat,shape)
	end
	local halves={}
	-- The 122-stud base hull matches the Kestrel's length before scaling.
	local carrierScale=5
	local armor,edge,deck=rgb(32,37,41),rgb(56,64,68),rgb(24,30,34)
	local keel,window,signal=rgb(65,36,36),rgb(11,22,27),rgb(235,82,52)
	local art=ReplicatedStorage:FindFirstChild("Thalassa cinematic art")
	local aft=art and art:FindFirstChild("Carrier Aft")
	local bow=art and art:FindFirstChild("Carrier Bow")
	local useImported=aft and aft:IsA("Model") and bow and bow:IsA("Model")
	local function wedge(boat,name,at,size,rotation,tint)
		local p=Instance.new("WedgePart")
		p.Name,p.Size,p.Color,p.Material=name,size,tint,Enum.Material.Metal
		p.CFrame=CFrame.new(origin+at)*rotation
		p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch=true,false,false,false
		p.Parent=boat
	end
	for i,side in {-1,1} do
		if useImported then
			local template=if side<0 then aft else bow
			local boat=template:Clone()
			boat.Name=if side<0 then "Rescue ship aft" else "Rescue ship bow"
			boat:ScaleTo(carrierScale)
			boat.Parent=folder
			halves[i]=boat
			continue
		end
		local boat=Instance.new("Model")
		boat.Name=if side<0 then "Rescue ship aft" else "Rescue ship bow"
		boat.WorldPivot=CFrame.new(origin+V(side*25,0,0))
		boat.Parent=folder
		halves[i]=boat

		local x=side*(if side<0 then 27 else 20)
		local length=if side<0 then 54 else 40
		build(boat,"Armored belt",x,3.05,0,length,9.15,19.7,armor)
		build(boat,"Recessed keel",x,-2.43,0,length,2.55,16.2,keel)
		build(boat,"Armored deck",x,7.72,0,length,.52,20.2,deck)
		for _,sign in {-1,1} do
			build(boat,"Hull chine",x,4.9,sign*9.85,length,.46,.22,edge)
			build(boat,"Deck lip",x,7.83,sign*10.09,length,.29,.22,edge)
			for j=1,4 do
				build(boat,"Recessed ventilation slot",side*(8+j*7),5.9,sign*9.87,3.2,.46,.11,deck)
			end
		end

		-- The two horizontal wedges taper the bow and transom in plan view.
		local nose=if side<0 then -57.5 else 50.5
		local tip=if side<0 then 7 else 21
		for _,sign in {-1,1} do
			local frame=CFrame.fromMatrix(V(0,0,0),V(0,side*sign,0),V(0,0,sign),V(side,0,0))
			wedge(boat,"Tapered armor plate",V(nose,3.05,sign*4.92),V(9.15,9.84,tip),frame,armor)
			wedge(boat,"Tapered deck plate",V(nose,7.72,sign*5.02),V(.52,10.04,tip),frame,deck)
			wedge(boat,"Tapered keel",V(nose,-2.43,sign*4.02),V(2.55,8.04,tip),frame,keel)
		end

		if side<0 then
			for _,tier in {
				{-19,10.1,28,4.4,16,armor},
				{-19,13.7,23,3.1,13.8,edge},
				{-17.4,16.18,18,2.02,12.5,armor},
				{-18.4,17.46,19,.63,13,deck},
			} do
				build(boat,"Slab bridge armor",tier[1],tier[2],0,tier[3],tier[4],tier[5],tier[6])
			end
			for _,sign in {-1,1} do
				for j=-2,2 do
					build(boat,"Armored observation slit",-17+j*2.8,16.5,sign*6.27,2.2,.48,.09,window)
				end
				build(boat,"Exhaust stack",-32,15.4,sign*4.3,5.1,6.5,3.1,armor)
				build(boat,"Exhaust cap",-32,18.65,sign*4.3,5.28,.45,3.25,deck)
				build(boat,"Bridge sensor housing",-8.1,15.65,sign*4.1,1.75,1.22,2.55,edge)
				build(boat,"Bridge sensor glass",-7.15,15.65,sign*4.1,.16,.78,1.48,window)
			end
			build(boat,"Forward bridge slit",-8.32,16.5,0,.1,.52,8.7,window)
			build(boat,"Mast foundation",-22,19.2,0,4.7,3.2,4.9,edge)
			local rake=build(boat,"Raked signal mast",-24.6,26.0,0,1.1,13.2,1.23,deck)
			rake.CFrame*=CFrame.Angles(0,0,.22)
			build(boat,"Radar crossarm",-25.1,30.9,0,.41,.36,10.9,edge)
			build(boat,"Radar slab",-25.5,32.23,0,.4,1.34,6.8,armor)
			build(boat,"Mast aerial",-25.7,35.5,0,.17,6,.19,deck)
			build(boat,"Mast warning light",-25.7,38.56,0,.32,.22,.32,signal,Enum.Material.Neon)
		else
			build(boat,"Forward armor housing",23,9.27,0,9.8,2.75,9.3,edge)
			build(boat,"Sensor shield",24.6,11.12,0,6.3,1.15,6.9,armor)
			build(boat,"Recessed bow sensor",27.8,11.1,0,.1,.46,4.4,window)
			for _,sign in {-1,1} do
				build(boat,"Bow position light",33.2,7.1,sign*8.1,.28,.38,1.18,signal,Enum.Material.Neon)
			end
			build(boat,"Recovery davit base",12,8.66,7.2,4.7,1.4,3.1,deck)
			build(boat,"Recovery davit pillar",12,11.1,7.2,1.24,4.8,1.2,edge)
			build(boat,"Recovery davit boom",12,13.55,11.4,.81,.62,9.6,edge)
		end
		for j=-2,2 do
			build(boat,"Exposed structural rib",side*.42,1.2+j*1.38,0,.35,.29,15.6,edge)
		end
		boat:ScaleTo(carrierScale)
	end
	local ocean=surf(folder,origin)
	deckRig(folder,origin)
	local line=tether(folder,origin)
	local attack=leviathan(folder,origin)
	local fracture=wreckage(folder,origin,halves)
	local wakes={}
	for j=1,24 do
		local p=part(folder,"Breaking wave",V(1,1,1),CF(origin),foam,Enum.Material.SmoothPlastic,Enum.PartType.Ball)
		p.CastShadow=false
		wakes[j]=p
	end
	local wash={}
	for i,side in {-1,1} do
		local e=plume(folder,"Bow spray",origin,false)
		e.Speed,e.Acceleration=NumberRange.new(5,17),V(-18,-11,side*10)
		e.Size,e.Lifetime=NumberSequence.new(3,14),NumberRange.new(.6,1.4)
		e.Enabled=true
		wash[i]=e
	end
	local air=sound(folder,"Salt air","rbxassetid://9112829678",0,true)
	air:Play()
	-- Short existing sounds from the dive. A beat of silence before the steel gives way.
	local cues={
		{2.0,"Recovery signal",9117060548,.28,.72,1.55},
		{5.7,"Winch",9116921176,.26,1.13,2.18},
		{7.84,"Latch",9114756916,.43,1,.56},
		{8.28,"Below deck",9114628818,.53,.43,3.45},
		{9.64,"Cable snap",9125668193,.56,1.17,.93},
		{9.9,"Displacement","rbxasset://sounds/impact_water.mp3",.48,.52,1.84},
		{10.64,"Impact",9114756916,.57,.46,1.62},
		{12.5,"Bulkheads",9125668193,.53,.43,1.75},
		{breakAt,"Deck tears",9125668193,.72,.73,2.8},
		{breakAt+.16,"Keel rupture","rbxasset://sounds/impact_explosion_03.mp3",.71,.54,4.25},
		{16.1,"Stern collapses",9114756916,.51,.38,1.5},
		{17.42,"Downflooding",9120592189,.34,.64,2.24},
		{20.16,"Distant contact",9117060548,.18,.57,2.6},
	}
	local distress=ReplicatedStorage:GetAttribute("KestrelSurfaceVoice")
	if not distress and reviewReady then distress=reviewPath.."MERCER_SURFACE.ogg" end
	if distress then
		table.insert(cues,{6.5,"Mercer distress",distress,.97,1,3.15})
	end
	for _,cue in cues do
		local id=if type(cue[3])=="number" then "rbxassetid://"..cue[3] else cue[3]
		local s=sound(folder,cue[2],id,0,false)
		s.PlaybackSpeed=cue[5]
		cue.sound=s
	end
	local grade=Instance.new("ColorCorrectionEffect")
	grade.Name="Surface light"
	grade.Parent=Lighting
	local last=-1
	local lastWater=-1
	return {
		cleanup=function()
			grade:Destroy()
			cleanup()
		end,
		draw=function(t,aspect,reduced)
			local ship=CF(origin)*voyage(t)
			local frames={}
			for i,side in {-1,1} do
				local frame=wreckFrame(t,ship,side)
				frames[i]=frame
				halves[i]:PivotTo(frame*CF(side*125,0,0))
				local e=wash[i]
				e.Parent.Position=ship*V(270,1,side*20)
				e.Rate=38*(1-ramp(t,1.7,9.3))
			end
			if t-lastWater>=1/30 then
				ocean(t)
				lastWater=t
				for j,p in wakes do
					local side=if j%2==0 then 1 else -1
					local wake=(j*.38197+t*.46)%1
					local fadeWake=ramp(t,5,9.7)
					local surge=ramp(t,9.3,12.2)
					local x=(294-187*wake)*(1-surge)+surge*(j-12.5)*23
					local frame=if x<0 then frames[1] else frames[2]
					-- Follow the listing hull at sea level and leave foam on the surface.
					local center=frame*V(x,0,side*(9+93*wake+(51-64*wake)*surge))
					local lift=math.sin(math.pi*wake)
					local clear=math.clamp((center.Y-origin.Y-16)/32,0,1)
					local alpha=(1-fadeWake+surge)*(1-clear)*lift
					p.Transparency=1-.6*alpha
					if alpha>.01 then
						p.Size=V(9+36*lift,1.2+1.9*lift,2+6*lift)
						p.CFrame=CF(center.X,origin.Y+.4,center.Z)*rot(0,side*(.46-.38*surge),0)
					end
				end
			end
			line(t,frames[2])
			attack(t,frames)
			fracture(t,frames)
			local fade=ramp(t,21.24,22.87)
			local hush=ramp(t,8.15,9.7)-.48*ramp(t,18.5,20.7)
			air.Volume=.42*ramp(t,.04,1.45)*(1-.95*hush)*(1-fade)
			for _,cue in cues do
				local since=t-cue[1]
				local s=cue.sound
				if last<cue[1] and since>=0 and since<.65 then s:Play() end
				if since>=0 and since<cue[6] then
					s.Volume=cue[4]*(1-ramp(since,if cue[2]=="Mercer distress" then 3 else cue[6]*.68,cue[6]))*(1-fade)
				elseif since>=cue[6] and s.Playing then s:Stop() end
			end
			last=t
			local chill=ramp(t,8.8,13.8)
			grade.TintColor=rgb(255,245,225):Lerp(rgb(197,221,236),chill)
			grade.Contrast=.08+.08*chill
			grade.Saturation=.08-.37*chill
			grade.Brightness=.13*(1-ramp(t,.15,1.73))-.055*chill
			local view,fov,focus=shots(t,math.clamp(aspect or 1.78,.38,3),reduced)
			return CF(origin)*view,math.max(1-ramp(t,0,.75),fade),fov,focus
		end,
	}
end

function Finale.drag(folder)
	local Breath=require(script.Parent:WaitForChild("DiveLastBreath"))
	local cleanup=settings(false)
	local origin=V(8400,2510,9000)
	local hull,markers=Breath.ship(folder)
	-- Enclose the stage. Even with clear skies from a prior rescue, the void
	-- must have no horizon or visible terrain.
	for _,axis in {V(1,0,0),V(0,1,0),V(0,0,1)} do
		for _,side in {-1,1} do
			part(folder,"Hadal dark",V(710,710,710)-axis*708,CF(origin+side*axis*350),rgb(1,6,11),Enum.Material.SmoothPlastic)
		end
	end
	local tentacles=arms(folder,6,22)
	local rings={suctionCups(folder,12),suctionCups(folder,12)}
	local spray=mist(folder,origin,foam)
	spray:Emit(88)
	local pull=sound(folder,"Tendril pull","rbxasset://sounds/action_falling.ogg",.45,false)
	pull.PlaybackSpeed=.38
	pull:Play()
	local lights={}
	for _,sign in {-1,1} do
		local lamp=part(folder,"Refraction",V(1,1,1),CFrame.new(origin),foam)
		lamp.Transparency=1
		local light=Instance.new("PointLight")
		light.Color=if sign==1 then rgb(98,191,218) else rgb(245,84,59)
		light.Range,light.Parent=60,lamp
		table.insert(lights,{lamp,light,sign})
	end
	return {
		cleanup=cleanup,
		draw=function(t,aspect,reduced)
			local grip=smooth((t-.6)/2.45)
			local buckle=smooth((t-2.9)/.47)
			local plunge=.17*buckle+.83*smooth((t-3.8)/6.7)
			local depth=plunge*164
			local ship=CFrame.new(origin+V(0,-depth,0))*CFrame.Angles(-plunge*.93,.15*grip,.29*grip-.55*buckle)
			if hull then
				hull:PivotTo(ship)
				for i,p in markers do p.Transparency=smooth((t-5.4-i%7*.17)/.39) end
			end
			for _,entry in lights do
				entry[1].CFrame=ship*CF(23,21,entry[3]*25)
				entry[2].Brightness=(3.6+1.3*math.sin(t*5))*(1-smooth((t-6.2)/3))
			end
			for i,limb in tentacles do
				local side=i%2==0 and 1 or -1
				local reach=smooth((t-.23*(i-1))/1.63)
				local z=(math.ceil(i/2)-2)*29
				local function curve(k)
					local a=-1.5+k*(1.3+reach*(3.6+.45*math.sin(t*1.4+i)))
					local r=17.8+22*(1-reach)+4*(1-grip)+.74*math.sin(i+t*2)
					local tail=(1-k)^5
					local x,y=math.cos(a),math.sin(a)
					return ship*V(side*(math.sign(x)*math.abs(x)^.66*r+tail*(17+8*math.sin(t+i))),
						math.sign(y)*math.abs(y)^.69*(r*.61)-tail*172-19*(1-reach),z+side*(13*k-6)+tail*11)
				end
				shape(limb,curve,11,0)
				if i==2 or i==4 then showCups(rings[i/2],curve,11,0) end
			end
			local width=math.clamp(1.65/(aspect or 1.8),1,1.55)
			local cam=origin+V((58+18*grip)*width,12-depth*.49+17*plunge,48-54*grip)
			local target=ship.Position+V(0,-6,21*(1-grip))
			spray.Parent.CFrame=CFrame.lookAt(cam,target)*CF(-21,-9,-39)
			spray.Rate=if t<7 then 9 else 2
			spray.Enabled=t>=1.4 and t<9
			return CFrame.lookAt(cam,target)*CFrame.Angles(0,0,reduced and 0 or .043*math.sin(5*t)*buckle*(1-plunge)),
				math.max(1-smooth(t/.4),smooth((t-7.55)/3.2)),if reduced then 67 else 64+11*buckle
		end,
	}
end

return Finale
