local Finish={}
local V=Vector3.new
local rgb=Color3.fromRGB
local metal,corroded,tread=Enum.Material.Metal,Enum.Material.CorrodedMetal,Enum.Material.DiamondPlate
local steel,casing,iron=rgb(88,112,118),rgb(41,57,60),rgb(29,38,41)
local bronze,coolant,oxygen=rgb(149,109,64),rgb(38,103,114),rgb(103,150,132)

function Finish.install(world)
	local hull=world:WaitForChild("Pressure hull • Survey refit")
	local existing=hull:FindFirstChild("Kestrel cabin service fitout")
	local frame=world.ShipEnvelope.CFrame
	local fittings=existing or Instance.new("Folder")
	fittings.Name="Kestrel cabin service fitout"
	local function room(name)
		local model=Instance.new("Model")
		model.Name=name
		model.Parent=fittings
		return model
	end
	local function part(parent,name,cf,size,color,material,shape)
		local p=Instance.new("Part")
		p.Name,p.Size,p.CFrame,p.Color,p.Material=name,size,frame*cf,color,material
		p.Shape=shape or Enum.PartType.Block
		p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
		p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
		p.Parent=parent
		return p
	end
	local function block(parent,name,at,size,color,material)
		return part(parent,name,CFrame.new(at),size,color,material)
	end
	local function pipe(parent,name,from,to,diameter,color,material)
		local cf=CFrame.lookAt((from+to)*.5,to)*CFrame.Angles(0,math.pi/2,0)
		return part(parent,name,cf,V((to-from).Magnitude,diameter,diameter),color,material or metal,Enum.PartType.Cylinder)
	end
	local function run(parent,name,diameter,color,material,points)
		for i=2,#points do
			local from,to=points[i-1],points[i]
			local axis=(to-from).Unit
			pipe(parent,name,from,to,diameter,color,material)
			if i<#points then
				part(parent,"Cast elbow",CFrame.new(to),V(1,1,1)*diameter*1.02,color,material,Enum.PartType.Ball)
			end
			if (to-from).Magnitude>=4 then
				for _,t in {.24,.76} do
					local coupling=from:Lerp(to,t)
					pipe(parent,"Union collar",coupling-axis*.11,coupling+axis*.11,diameter*1.37,steel,corroded)
					pipe(parent,"Rubber seal",coupling-axis*.04,coupling+axis*.04,diameter*1.43,iron,Enum.Material.Rubber)
				end
			end
		end
	end
	local function grille(parent,side,y,z,height,length)
		local x=side*13.73
		block(parent,"Pressed steel vent surround",V(x,y,z),V(.34,height,length),steel,corroded)
		block(parent,"Vent recess",V(x-side*.194,y,z),V(.06,height-.25,length-.26),iron,metal)
		for i=-2,2 do
			block(parent,"Angled vent slat",V(x-side*.237,y+i*(height-.35)/5,z),V(.105,.09,length-.33),casing,metal)
		end
	end
	local function panel(parent,side,z,y,width,height,color,material)
		local x=side*13.72
		block(parent,"Flush service panel",V(x,y,z),V(.25,height,width),color,material)
		for _,ySide in {-1,1} do
			for _,zSide in {-1,1} do
				local at=V(x-side*.135,y+ySide*(height/2-.17),z+zSide*(width/2-.18))
				pipe(parent,"Captive fastener",at,at-V(side*.08,0,0),.105,steel,metal)
			end
		end
	end
	local function wheel(parent,x,y,z,r)
		local hub=V(x,y,z)
		local function at(angle,rad)
			return hub+V(0,math.cos(angle)*rad,math.sin(angle)*rad)
		end
		pipe(parent,"Valve stem",hub,hub+V(.61,0,0),.35,steel)
		for i=0,7 do
			local a=i*math.pi/4
			pipe(parent,"Valve rim",at(a,r),at(a+math.pi/4,r),.16,bronze,corroded)
		end
		for i=0,2 do
			pipe(parent,"Valve spoke",hub,at(i*2*math.pi/3,r),.12,bronze,corroded)
		end
	end

	if not fittings:FindFirstChild("Drive hall pipe passage") then
		local passage=room("Drive hall pipe passage")
		local center,halfWidth=2.35,1.95
		local floor,ceiling=-4.84,1.9
		local height=ceiling-floor
		local function liner(name,at,size,color,material)
			local p=block(passage,name,at,size,color,material)
			p.CanCollide,p.CanQuery=true,true
		end
		-- Leave the existing sliding door and its trim free at z=12.
		for _,section in {{7.8,11.58},{12.42,18.2}} do
			local first,last=section[1],section[2]
			local length,mid=last-first,(first+last)/2
			liner("Insulated overhead",V(center,ceiling+.43,mid),
				V(halfWidth*2+2,.86,length),casing,metal)
			block(passage,"Diamond plate walkway",V(center,floor-.018,mid),
				V(halfWidth*2,.035,length),steel,tread)
			for _,side in {-1,1} do
				local edge=center+side*halfWidth
				liner("Thick pressure liner",V(edge+side*.51,(floor+ceiling)/2,mid),
					V(1.02,height,length),casing,corroded)
				for i,y in {-3.66,-2.9,-.17,.48,1.21} do
					local x=edge+side*.1
					local diameter=if i==3 then .58 else .26
					run(passage,if i==3 then "Hydraulic return" else "Recessed service pipe",
						diameter,if i==3 then bronze elseif i%2==0 then coolant else steel,corroded,
						{V(x,y,first+.13),V(x,y,last-.13)})
				end
			end
			local lampColor=rgb(241,176,95)
			local lens=block(passage,"Pipe passage work light",V(center,ceiling-.04,mid),
				V(.21,.085,1.16),lampColor,Enum.Material.Neon)
			local lamp=Instance.new("SurfaceLight")
			lamp.Face,lamp.Color,lamp.Range,lamp.Angle=Enum.NormalId.Bottom,lampColor,7,110
			lamp.Brightness,lamp.Shadows=.63,true
			lamp:SetAttribute("OutputScale",.63)
			lamp.Parent=lens
		end
	end
	if existing then return end

	local bridge=room("Bridge ventilation and signal raceway")
	for _,side in {-1,1} do
		run(bridge,"Insulated signal conduit",.27,steel,metal,{
			V(side*9.8,3.5,-56),V(side*9.8,3.5,-51),V(side*11.7,3.1,-47),V(side*11.7,3.1,-36),
		})
		grille(bridge,side,3.12,-42,1.12,4.6)
		panel(bridge,side,-49,-2.75,4,1.48,casing,metal)
	end

	local berths=room("Berth ventilation and acoustic lining")
	for _,side in {-1,1} do
		run(berths,"Insulated ventilation tube",.48,casing,Enum.Material.Rubber,{
			V(side*10.7,3.7,-32.2),V(side*10.7,3.7,-25),V(side*12.4,3.05,-23.9),
		})
		grille(berths,side,3.12,-30.6,1.15,3.55)
		panel(berths,side,-27,-3.6,3.2,1.1,iron,Enum.Material.Fabric)
	end

	local mess=room("Galley services")
	run(mess,"Galley copper supply",.21,bronze,corroded,{
		V(-12.9,-2,-20.8),V(-12.9,2.3,-20.8),V(-12.9,2.3,-14),V(-12.9,.65,-14),
	})
	panel(mess,-1,-20.5,.03,2.3,2.2,steel,metal)
	grille(mess,-1,3.12,-17.8,1.18,4.1)
	for _,z in {-20.6,-16.9,-13.35} do
		panel(mess,1,z,-3.6,2.55,1.08,casing,tread)
	end

	local lock=room("Dive lock oxygen and drainage")
	for _,side in {-1,1} do
		run(lock,"Air manifold",.36,oxygen,metal,{
			V(side*10.2,3.15,-11),V(side*10.2,3.15,-6),V(side*12.4,2.95,-2),V(side*12.4,2.95,8.9),
		})
		for _,z in {-8.2,-5.6,1.5,8.8} do
			local x=side*12.8
			pipe(lock,"Manifold takeoff",V(x,2.93,z),V(x,2.27,z),.19,bronze)
			pipe(lock,"Manifold union",V(x,2.58,z),V(x,2.39,z),.31,steel,corroded)
		end
	end
	for _,z in {-8.7,-5.8,8.8} do
		panel(lock,1,z,-3.9,2.1,1.1,steel,tread)
	end

	local drive=room("Drive coolant headers and bypass valves")
	for i,material in {corroded,metal} do
		local y=2.4+(i-1)*1.18
		run(drive,if i==1 then "Hot return header" else "Coolant feed header",.83,
			if i==1 then bronze else coolant,material,{
			V(-11.8,-.85,13.8+i),V(-11.8,y,13.8+i),V(-11.8,y,24+i),V(-10.2,y,27.2+i),V(-10.2,-.72,27.2+i),
		})
	end
	wheel(drive,-11.2,2.36,20.5,.69)
	wheel(drive,-9.6,.72,28.5,.53)
	grille(drive,-1,2.9,22.1,1.4,3.4)
	panel(drive,1,22.8,3.18,5.8,1.45,casing,tread)

	local lab=room("Wet lab filtration and clean-air housing")
	run(lab,"Swab-clean stainless feed",.29,steel,metal,{
		V(12.6,.9,28.5),V(12.6,3.15,28.5),V(12.6,3.15,38),V(12.6,1.76,38),
	})
	for _,z in {31.45,32.65,33.85} do
		pipe(lab,"Inline filter canister",V(12.55,1.93,z),V(12.55,3.12,z),.72,steel)
		pipe(lab,"Filter retaining cap",V(12.55,1.89,z),V(12.55,2.07,z),.78,casing)
	end
	grille(lab,1,2.4,36.2,.95,2.6)
	panel(lab,1,35.65,-2.65,3.25,1.04,steel,metal)

	local skins=hull:FindFirstChild("Kestrel pressure doors")
	if skins then
		for _,p in skins:GetDescendants() do
			if not p:IsA("BasePart") then continue end
			if p.Name=="Pressed steel panel" then
				p.Material,p.Color=corroded,rgb(66,83,87)
			elseif p.Name=="Opaque pressure bulkhead" then
				p.Material,p.Color=metal,rgb(57,77,81)
			elseif p.Name=="Rebated jamb" then
				p.Material,p.Color=tread,steel
			end
		end
	end

	for _,spec in {
		{bridge,-38,9.7,4.4},{berths,-29,10.1,4.3},{mess,-18,11,4.0},
		{lock,5.5,11.86,5.4},{drive,20.5,7.7,5.6},{lab,32.9,9.4,4.2},
	} do
		-- These plates are visual only. Existing room floors and ramp retain collision.
		for _,side in {-1,1} do
			block(spec[1],"Stippled service tread",V(side*spec[3],-4.744,spec[2]),
				V(2.6,.046,spec[4]),rgb(64,75,76),tread)
		end
	end
	fittings.Parent=hull
end

return Finish
