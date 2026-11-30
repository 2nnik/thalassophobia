-- Client presentation for the Pursuer and the two ascent endings.
local Lighting=game:GetService("Lighting")
local RunService=game:GetService("RunService")
local SoundService=game:GetService("SoundService")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Finale={}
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

function Finale.rescue(folder)
	local cleanup=settings(true)
	local origin=V(8200,2430,9300)
	local white,navy,orange=rgb(204,212,204),rgb(30,61,80),rgb(219,124,72)
	local function build(parent,name,x,y,z,w,h,l,tint,mat,shape)
		return part(parent,name,V(w,h,l),CFrame.new(origin+V(x,y,z)),tint,mat,shape)
	end
	build(folder,"Open ocean",0,-.65,0,1800,1.2,1800,rgb(35,115,157),Enum.Material.Glass)
	build(folder,"Clear blue horizon",0,168,-610,1500,520,2,rgb(91,168,229),Enum.Material.Neon)
	local band=build(folder,"Bright sea haze",0,14,-608,1500,42,1,rgb(156,201,229),Enum.Material.Neon)
	band.Transparency=.38
	local sun=build(folder,"Afternoon sun",-195,114,-606,17,17,17,rgb(255,244,214),Enum.Material.Neon,Enum.PartType.Ball)
	sun.CastShadow=false
	build(folder,"Kestrel deck",0,1.7,6,16,.55,29,navy,Enum.Material.DiamondPlate)
	build(folder,"Surface hatch",0,2.1,12.4,5.1,.42,5.1,white,Enum.Material.Metal)
	for _,side in {-1,1} do
		local x=side*7.52
		for _,z in {-6,1,8,15} do build(folder,"Deck rail post",x,3.7,z,.19,2.7,.19,white) end
		build(folder,"Deck safety rail",x,5,4.5,.2,.2,21,white)
	end
	build(folder,"Bow rail",0,4.93,-6,15.1,.19,.23,white)
	for x=-6,6,2 do build(folder,"Bow rail upright",x,3.62,-6,.18,2.6,.18,white) end
	local waves={}
	local rng=Random.new(91)
	for i=1,56 do
		local x,z=rng:NextNumber(-155,155),rng:NextNumber(-180,31)
		local p=build(folder,"Wind ripples",x,.08,z,rng:NextNumber(1,8),.045,rng:NextNumber(.19,.62),foam,Enum.Material.SmoothPlastic)
		p.Transparency=.68
		waves[i]={p=p,x=x,z=z}
	end
	local halves={}
	local carrierScale=2.45
	local templates=ReplicatedStorage:FindFirstChild("Thalassa cinematic art")
	for i,side in {-1,1} do
		local template=templates and templates:FindFirstChild(if side<0 then "Carrier Aft" else "Carrier Bow")
		if template then
			local boat=template:Clone()
			boat.Parent=folder
			boat:ScaleTo(carrierScale)
			halves[i]=boat
			continue
		end
		local boat=Instance.new("Model")
		boat.Name=if side<0 then "Rescue ship aft" else "Rescue ship bow"
		boat.WorldPivot=CFrame.new(origin+V(side*25,0,-43))
		boat.Parent=folder
		halves[i]=boat
		local x=side*25
		build(boat,"Armored carrier hull",x,2.15,-43,49,8.3,19.8,navy)
		build(boat,"Painted waterline",x,-.13,-43,49,1.35,20.05,orange)
		build(boat,"Carrier flight deck",x,6.59,-43,49,.55,24.2,navy,Enum.Material.DiamondPlate)
		build(boat,"Hull end",side*50,2.12,-43,9,8.23,17.65,navy,Enum.Material.Metal,Enum.PartType.Ball)
		for j=-2,2 do
			build(boat,"Landing stripe",x+j*7,6.88,-43,.25,.025,9,white)
		end
		for _,z in {-51.7,-34.25} do
			build(boat,"Rescue vessel railing",x,8.1,z,48.8,.17,.17,white)
			for j=-4,4 do build(boat,"Deck rail upright",x+j*5.1,7.4,z,.17,1.42,.17,white) end
		end
		for _,dx in {-18,-10,-2,6,14} do
			build(boat,"Cabin porthole",x+dx,4.25,-33.94,1,.70,.20,rgb(103,160,181),Enum.Material.Glass)
		end
		if side==-1 then
			build(boat,"Wheelhouse",x-7,11.1,-43,22,8.1,13.7,white)
			build(boat,"Wheelhouse roof",x-7,15.33,-43,23,.42,14,navy)
			for j=-2,2 do build(boat,"Wheelhouse window",x-7+j*3.93,12.7,-36.04,2.93,2.02,.18,rgb(39,81,105),Enum.Material.Glass) end
			build(boat,"Rescue mast",x-10,19,-43,.43,7.59,.43,white)
			build(boat,"Rescue antenna",x-10,22.45,-43,5.43,.16,.16,white)
			build(boat,"Armored island tier",x-8,16,-48,13.8,5.6,9.05,navy)
			build(boat,"Island bridge",x-9.6,19.8,-49,9.2,2.35,7.48,white)
			build(boat,"Radar mast",x-10,23.6,-49,.39,7.5,.39,navy)
			build(boat,"Radar array",x-10,26.56,-49,5.9,.32,.76,white)
		else
			build(boat,"Recovery crane pedestal",x-7,11.1,-43,2.2,8.45,2.2,orange)
			build(boat,"Recovery crane jib",x-7,15.45,-33.5,1.2,.9,19.5,orange)
			build(boat,"Deck rescue container",x+7,8.3,-43,13,3.2,6.4,white)
			local ramp=build(boat,"Raised bow deck",51.4,8.23,-43,14.85,.75,21.9,navy,Enum.Material.DiamondPlate)
			ramp.CFrame*=CFrame.Angles(0,0,.27)
		end
		-- End caps are under the rails until the ship separates.
		for j=-2,2 do build(boat,"Exposed structural rib",side*.45,1.5+j*1.4,-42,.28,.26,15.6,rgb(103,117,113)) end
		boat:ScaleTo(carrierScale)
	end
	local birds={}
	for i=1,8 do
		local a=build(folder,"Gull wing",0,1,0,1.8,.08,.61,white)
		local b=a:Clone()
		b.Parent=folder
		birds[i]={a,b}
	end
	local cable=build(folder,"Recovery cable",0,1,0,.1,.1,.1,navy)
	local hook=build(folder,"Recovery grab",0,1,0,.9,1.3,.72,orange)
	local tentacles=arms(folder,8,21)
	local cups={}
	for i=1,#tentacles do cups[i]=suctionCups(folder,9) end
	local spray={}
	for i,x in {-85,-45,-12,24,59,93} do
		spray[i]=mist(folder,origin+V(x,5,-53+(i%2)*10),foam)
	end
	local debris={}
	for i=1,18 do
		debris[i]=build(folder,"Torn carrier fragment",0,0,0,1+(i%3)*1.1,.15+(i%4)*.28,1+(i%5)*.33,
			if i%3==0 then orange else navy)
		debris[i].Transparency=1
	end
	local ocean=sound(folder,"Clear air and seabirds","rbxassetid://9112829678",.43,true)
	local strain=sound(folder,"Recovery line straining","rbxasset://sounds/action_falling.ogg",.44,false)
	strain.PlaybackSpeed=.54
	local rupture=sound(folder,"Rescue ship structural break","rbxasset://sounds/impact_explosion_03.mp3",.67,false)
	rupture.PlaybackSpeed=.57
	ocean:Play()
	local latched,broken
	return {
		cleanup=cleanup,
		draw=function(t)
			local open=smooth(t/4.3)
			local closing=smooth((t-2.2)/6)
			local grab=smooth((t-9)/4.4)
			local split=smooth((t-14)/4.9)
			local shipZ=-83-94*(1-closing)
			local haulX=53*(1-closing)
			for i,side in {-1,1} do
				local bend=.028*math.sin(t*.8)+side*(.09*grab+.48*split)
				halves[i]:PivotTo(CFrame.new(origin+V(side*(25*carrierScale+split*37)+haulX,-split*(9+i*3),shipZ+side*split*17))*
					CFrame.Angles(.14*grab-.23*split,side*.21*split,bend))
			end
			local start=origin+V(15*carrierScale+haulX,15.44*carrierScale-split*22,shipZ+31*carrierScale)
			local endAt=start:Lerp(origin+V(2.8,7.3,-2),smooth((t-5)/4))
			endAt+=V(16*split,6*grab-9*split,0)
			cylinder(cable,start,endAt,.093)
			hook.CFrame=CFrame.new(endAt)*CFrame.Angles(0,.5,t*.26)
			if t>=9 and not latched then latched=true;strain:Play();spray[1]:Emit(65) end
			if t>=14 and not broken then
				broken=true;rupture:Play()
				for _,e in spray do e:Emit(105) end
			end
			for i,limb in tentacles do
				local x=(i-4.5)*26
				local side=if i%2==0 then 1 else -1
				local onset=8.12+(i%4)*.43
				local curl=smooth((t-onset)/4.08)
				local wave=t*2.28+i*.83
				local function curve(k)
					local angle=k*(4.32+curl*.53+(i%3)*.21)-1.21
					local y=-17+curl*(12+math.sin(angle)*(35+i%3*6)+k*15)
					local z=shipZ+side*(11+math.cos(angle)*(28-k*7))+7*math.sin(k*3.8+wave)*k
					return origin+V(x+haulX+(side*14+math.sin(wave)*4)*math.sin(k*math.pi*.92),y,z)
				end
				local alpha=1-smooth((t-onset)/.76)
				local radius=7.5+(i%3)*1.27
				shape(limb,curve,radius,alpha)
				showCups(cups[i],curve,radius,alpha)
			end
			for i,piece in debris do
				local f=math.max(0,t-14)
				local angle=i*2.399
				piece.Transparency=if f>0 then smooth((f-2.3)/2) else 1
				piece.CFrame=CFrame.new(origin+V(math.cos(angle)*f*(6+i%4*4),
					7+f*(14+i%5*3)-4.15*f*f,shipZ+math.sin(angle)*f*11))*
					CFrame.Angles(f*(1+i%3),f*1.4,f*.91)
			end
			for i,bird in birds do
				local yaw=t*.47+i*.64
				local at=origin+V(math.sin(yaw)*(41+i*3),31+(i%3)*4+math.sin(t*1.5+i),-48+math.cos(yaw)*25)
				local base=CFrame.lookAt(at,at+V(math.cos(yaw),0,-math.sin(yaw)))
				for j,side in {-1,1} do
					bird[j].CFrame=base*CFrame.Angles(0,0,side*math.sin(t*8+i)*.52)*CFrame.new(side*.86,0,0)
				end
			end
			for i,r in waves do
				r.p.CFrame=CFrame.new(origin+V(r.x+math.sin(t+i)*1.2,.03+.22*math.sin(t*2+i),r.z+t*.62))
				r.p.Transparency=.68+.19*math.sin(t*2+i)
			end
			local retreat=smooth((t-11.1)/3.9)
			local camera=origin+V(-.7+2.1*open-36*retreat,4.82+2.25*open+19*retreat+split*.9,12.4-15.5*open+57*retreat)
			camera+=V(.24*math.sin(t*4)*split,.22*math.sin(t*6.3)*split,0)
			local look=origin+V(5+haulX*.4,17+7*split,shipZ)
			return CFrame.lookAt(camera,look),math.max(1-smooth(t/.65),smooth((t-20.3)/2.55))
		end,
	}
end

function Finale.drag(folder)
	local cleanup=settings(false)
	local origin=V(8400,2510,9000)
	local cage=part(folder,"Kestrel silhouette",V(18,9,44),CFrame.new(origin+V(0,3,-10)),
		rgb(33,53,59),Enum.Material.Metal,Enum.PartType.Ball)
	local marker=part(folder,"Fading deck lights",V(5,.2,14),cage.CFrame*CFrame.new(0,4.2,0),rgb(231,89,67),Enum.Material.Neon)
	local tentacles=arms(folder,6,14)
	local spray=mist(folder,origin,foam)
	spray:Emit(88)
	local pull=sound(folder,"Tendril pull","rbxasset://sounds/action_falling.ogg",.45,false)
	pull.PlaybackSpeed=.38
	pull:Play()
	return {
		cleanup=cleanup,
		draw=function(t)
			local grip=smooth((t-.8)/2.2)
			local plunge=smooth((t-2.25)/8.1)
			local cam=origin+V(2.5*math.sin(t*.75)*grip,-2-94*plunge,7+7*plunge)
			spray.Parent.CFrame=CFrame.new(cam+V(.4,.7,-4))
			spray.Rate=if t<9 then 18 else 0
			spray.Enabled=t>=1.5 and t<9
			local at=cam:Lerp(cage.Position,.6)
			local target=cage.Position:Lerp(cam+V(-7,-28,-9),smooth((t-5.3)/4))
			for i,limb in tentacles do
				local phase=i*1.04
				local radial=V(math.cos(phase),0,math.sin(phase))
				shape(limb,function(k)
					return at+radial*(29*(1-k)+k*k*(8-7*grip))+V(0,-19*(1-k)+6*math.sin(k*4+t+i),0)
				end,3.8,1-smooth(t/.94))
			end
			marker.Transparency=math.clamp(plunge*.9,0,1)
			return CFrame.lookAt(cam,target)*CFrame.Angles(0,0,.09*grip*math.sin(t*2.5)),
				math.max(1-smooth(t/.55),smooth((t-7.3)/4.2))
		end,
	}
end

return Finale
