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
	for x=-1,1 do
		for z=-1,1 do
			local sea=build(folder,"Open ocean",x*1980,-.65,z*1980,1980,1.2,1980,rgb(39,91,117),Enum.Material.Glass)
			sea.CastShadow=false
		end
	end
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
	local birds={}
	for i=1,8 do
		local a=build(folder,"Gull wing",0,1,0,1.8,.08,.61,white)
		local b=a:Clone()
		b.Parent=folder
		birds[i]={a,b}
	end
	local cable=build(folder,"Recovery cable",0,1,0,.1,.1,.1,navy)
	local hook=build(folder,"Recovery grab",0,1,0,.65,1.02,.57,rgb(128,96,60))
	local wake={}
	for i=1,18 do
		local streak=build(folder,"Bow wash",0,0,0,1,.03,1,foam,Enum.Material.SmoothPlastic)
		streak.CastShadow=false
		wake[i]=streak
	end
	local tentacles=arms(folder,8,21)
	local cups={}
	for i=1,#tentacles do cups[i]=suctionCups(folder,9) end
	local spray={}
	for i=1,6 do
		spray[i]=mist(folder,origin,foam)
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
			local turn=smooth((t-9.5)/5.7)
			local heading=CFrame.Angles(0,-1.27+.94*turn,0)
			local bowEntry=CFrame.new(origin+V(4,0,-104-155*(1-closing)))*heading*CFrame.new(-61*carrierScale,0,0)
			local broadside=CFrame.new(origin+V(6,0,-324))*heading
			local ship=bowEntry:Lerp(broadside,turn)
			for i,side in {-1,1} do
				local bend=.028*math.sin(t*.8)+side*(.09*grab+.48*split)
				halves[i]:PivotTo(ship*CFrame.new(side*(25*carrierScale+split*72),-split*(20+i*7),side*split*34)*
					CFrame.Angles(.14*grab-.23*split,side*.21*split,bend))
			end
			local start=halves[2]:GetPivot():PointToWorldSpace(V(-13,13.55,16)*carrierScale)
			local endAt=start:Lerp(origin+V(2.8,4.9,-2),smooth((t-5)/4)*(1-split))
			endAt+=V(16*split,6*grab-9*split,0)
			cylinder(cable,start,endAt,.093)
			hook.CFrame=CFrame.new(endAt)*CFrame.Angles(0,.5,t*.26)
			for i,streak in wake do
				local side=if i%2==0 then 1 else -1
				local drift=(t*.85+i*.37)%1
				streak.Size=V(18+44*drift,.035,1.4+2*drift)
				streak.CFrame=ship*CFrame.new(303-drift*185,.05,side*(6+drift*53+i%4*2.4))*CFrame.Angles(0,side*.29,0)
				streak.Transparency=.43+.4*drift+.17*turn
			end
			for i,emitter in spray do
				emitter.Parent.Position=ship:PointToWorldSpace(V((i-3.5)*82,4,if i%2==0 then 53 else -53))
			end
			if t>=9 and not latched then latched=true;strain:Play();spray[1]:Emit(65) end
			if t>=14 and not broken then
				broken=true;rupture:Play()
				for _,e in spray do e:Emit(105) end
			end
			for i,limb in tentacles do
				local x=(i-4.5)*52
				local side=if i%2==0 then 1 else -1
				local onset=8.12+(i%4)*.43
				local curl=smooth((t-onset)/4.08)
				local wave=t*2.28+i*.83
				local function curve(k)
					local angle=k*(4.32+curl*.53+(i%3)*.21)-1.21
					local y=-32+curl*(29+math.sin(angle)*(72+i%3*12)+k*36)
					local z=side*(21+math.cos(angle)*(58-k*14))+14*math.sin(k*3.8+wave)*k
					return ship:PointToWorldSpace(V(x+(side*28+math.sin(wave)*8)*math.sin(k*math.pi*.92),y,z))
				end
				local alpha=1-smooth((t-onset)/.76)
				local radius=14+(i%3)*2.5
				shape(limb,curve,radius,alpha)
				showCups(cups[i],curve,radius,alpha)
			end
			for i,piece in debris do
				local f=math.max(0,t-14)
				local angle=i*2.399
				piece.Transparency=if f>0 then smooth((f-2.3)/2) else 1
				piece.CFrame=ship*CFrame.new(math.cos(angle)*f*(12+i%4*7),
					13+f*(25+i%5*4)-8.5*f*f,math.sin(angle)*f*23)*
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
			local retreat=smooth((t-10.3)/4.8)
			local camera=origin+V(-.7+2.1*open-113*retreat,4.82+2.25*open+96*retreat,12.4-3.8*open+127*retreat)
			camera+=V(.24*math.sin(t*4)*split,.22*math.sin(t*6.3)*split,0)
			local look=bowEntry:PointToWorldSpace(V(212,54,0)):Lerp(ship.Position+V(0,42,0),retreat)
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
