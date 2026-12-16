local Art={}
local V=Vector3.new
local C=Color3.fromRGB
local metal,wear,tread=Enum.Material.Metal,Enum.Material.CorrodedMetal,Enum.Material.DiamondPlate
local dark,steel,ivory=C(25,41,45),C(89,112,116),C(174,183,165)
local amber,cyan=C(224,157,61),C(79,184,190)

local function make(parent,name,cf,size,material,color,shape)
	local p=Instance.new("Part")
	p.Name,p.CFrame,p.Size,p.Material,p.Color=name,cf,size,material,color
	p.Shape=shape or Enum.PartType.Block
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch=true,false,false,false
	p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
	p.Parent=parent
	return p
end

local function finish(p,material,color)
	p.Material,p.Color=material,color
end

local function retire(p)
	p:SetAttribute("PreBlenderTransparency",nil)
	p.Transparency,p.CanCollide,p.CanQuery,p.CanTouch=1,false,false,false
end

local palettes={
	ENGINE={C(73,60,42),amber},
	SONAR={C(34,78,75),C(135,206,177)},
	OPTICS={C(46,70,91),cyan},
	["LIFE SUPPORT"]={C(58,76,64),ivory},
	["CABIN LIGHTS"]={C(59,68,79),amber},
}

local function facePanel(skins,plinth,body,accent)
	local at=plinth.CFrame*CFrame.new(0,0,-plinth.Size.Z*.5)
	local width=plinth.Size.X
	make(skins,"Pressed cabinet face",at*CFrame.new(0,-.06,-.063),V(width-.27,2.15,.15),metal,body)
	make(skins,"Inset access plate",at*CFrame.new(0,-.01,-.151),V(width-.63,1.67,.075),metal,dark)
	make(skins,"Enamel identification rail",at*CFrame.new(0,.69,-.2),V(width-.79,.16,.057),metal,accent)
	make(skins,"Brushed kick plate",at*CFrame.new(0,-1.03,-.143),V(width-.36,.16,.074),tread,steel)
	for _,side in {-1,1} do
		for _,y in {-.67,.42} do
			make(skins,"Panel fastener",at*CFrame.new(side*(width/2-.39),y,-.198),V(.11,.11,.07),metal,ivory)
		end
	end
	for row=0,4 do
		make(skins,"Louver",at*CFrame.new(width*.23,.32-row*.15,-.2)*CFrame.Angles(.46,0,0),
			V(width*.30,.062,.13),metal,body:Lerp(steel,.35))
	end
end

local function stations(world)
	local models=world:FindFirstChild("Stations")
	if not models or models:FindFirstChild("Kestrel station trim") then return end
	local trim=Instance.new("Folder")
	trim.Name="Kestrel station trim"
	for name,palette in palettes do
		local station=models:FindFirstChild(name)
		if not station then continue end
		local body,accent=palette[1],palette[2]
		for _,p in station:GetDescendants() do
			if not p:IsA("BasePart") then continue end
			if p.Name=="Chassis" or p.Name=="Cabinet" or p.Name=="Station header" then
				finish(p,metal,body)
			elseif p.Name=="Face" or p.Name=="Plinth" then
				finish(p,metal,body)
			elseif p.Name=="Instrument bezel" or p.Name=="Hazard trim" or p.Name=="Cylinder strap" then
				finish(p,metal,accent)
			end
		end
		local plinth=station:FindFirstChild("Plinth")
		if plinth then facePanel(trim,plinth,body,accent) end
	end
	for index=1,3 do
		local station=models:FindFirstChild("Section"..index)
		if not station then continue end
		local plate,label=station:FindFirstChild("Pressure plate"),station:FindFirstChild("Section label")
		if plate then
			finish(plate,wear,C(79,66,48))
			for _,side in {-1,1} do
				make(trim,"Repair plate edge",plate.CFrame*CFrame.new(side*(plate.Size.X/2-.075),0,-.152),
					V(.12,plate.Size.Y-.15,.075),metal,amber)
			end
		end
		if label then finish(label,metal,C(55,49,35)) end
	end
	local airlock=models:FindFirstChild("Starboard airlock")
	if airlock then
		for _,p in airlock:GetDescendants() do
			if not p:IsA("BasePart") then continue end
			if p.Name=="Dog bolt" or p.Name=="Hand wheel" then finish(p,metal,amber)
			elseif p.Name=="Pressure door" then finish(p,wear,C(67,94,99))
			elseif p.Name=="Bulkhead" then finish(p,metal,C(32,56,62)) end
		end
	end
	local battery=models:FindFirstChild("Battery stack")
	if battery then
		for _,p in battery:GetDescendants() do
			if not p:IsA("BasePart") then continue end
			if p.Name=="Accumulator" then
				finish(p,wear,C(75,83,52))
				for _,y in {-1.08,.90} do
					make(trim,"Insulated battery band",p.CFrame*CFrame.new(0,y,0),
						V(p.Size.X+.07,.12,p.Size.Z+.07),metal,C(134,144,110))
				end
			elseif p.Name=="Top terminal" then finish(p,metal,C(182,117,64)) end
		end
	end
	local sampler=models:FindFirstChild("Sampler")
	if sampler then
		local tray=sampler:FindFirstChild("Collection tray")
		local arm=sampler:FindFirstChild("Arm")
		if tray then finish(tray,tread,C(68,98,104)) end
		if arm then finish(arm,wear,steel) end
	end
	trim.Parent=models
end

local roomMaterials={
	["Machinery room CorrodedMetal"]={metal,C(55,92,99)},
	["Machinery room CorrodedMetal.001"]={wear,C(185,101,52)},
	["Machinery room CorrodedMetal.002"]={metal,C(179,144,81)},
	["Machinery room DiamondPlate"]={tread,C(83,106,110)},
	["Machinery room DiamondPlate.001"]={tread,C(69,78,80)},
	["Machinery room Metal"]={metal,C(51,72,79)},
	["Machinery room Metal.001"]={metal,C(41,127,139)},
	["Machinery room Metal.002"]={metal,C(129,151,147)},
	["Machinery room Rubber"]={Enum.Material.Rubber,C(29,38,41)},
}
local retiredMotor={
	["Thrust bed"]=true,["Turbine pressure housing"]=true,["Casing ring"]=true,["Forward bearing cap"]=true,
	["Heat supply elbow"]=true,["Primary coolant line"]=true,["Return manifold"]=true,
	["Drive running indicator"]=true,["Turbine barrier post"]=true,["Turbine barrier handrail"]=true,
}

local function hullArt(world)
	local hull=world["Pressure hull • Survey refit"]
	if hull:FindFirstChild("Kestrel surface and machinery detail") then return end
	local overlay=Instance.new("Folder")
	overlay.Name="Kestrel surface and machinery detail"
	local frame=world.ShipEnvelope.CFrame
	local function box(parent,name,x,y,z,size,material,color)
		return make(parent,name,frame*CFrame.new(x,y,z),size,material,color)
	end
	local function pipe(parent,name,from,to,diameter,material,color)
		local delta=to-from
		local up=if math.abs(delta.Unit.Y)>.98 then Vector3.zAxis else Vector3.yAxis
		local cf=frame*CFrame.lookAt((from+to)*.5,to,up)*CFrame.Angles(0,math.pi/2,0)
		return make(parent,name,cf,V(delta.Magnitude,diameter,diameter),material,color,Enum.PartType.Cylinder)
	end
	local imported=hull:FindFirstChild("Kestrel Blender finish")
	if imported then
		for _,p in imported:GetDescendants() do
			if p:IsA("MeshPart") then
				local palette=roomMaterials[p.Name]
				if palette then finish(p,palette[1],palette[2])
				elseif p.Name:match("^Kestrel engineering__") then retire(p) end
			end
		end
	end
	local engineering=hull["Kestrel observation submarine"]:FindFirstChild("Drive hall")
	if engineering then
		for _,p in engineering:GetDescendants() do
			if p:IsA("BasePart") and retiredMotor[p.Name] then
				p:SetAttribute("DriveRunningIndicator",nil)
				retire(p)
			end
		end
	end
	local service=hull["Kestrel cabin service fitout"]:FindFirstChild("Drive coolant headers and bypass valves")
	if service then
		for _,p in service:GetChildren() do if p:IsA("BasePart") then retire(p) end end
	end
	local motor=Instance.new("Model")
	motor.Name,motor.Parent="Transverse propulsion package",overlay
	local y,z=-2.85,19.22
	local base=box(motor,"Isolated thrust bed",-9.64,-4.68,z,V(7.1,.29,2.43),tread,dark)
	base.CanCollide,base.CanQuery=true,true
	for _,x in {-12.65,-10.49,-8.09,-6.53} do
		box(motor,"Resilient mounting foot",x,-4.37,z,V(.33,.55,2.23),metal,steel)
	end
	local case=pipe(motor,"Cast reducer case",V(-13.05,y,z),V(-6.37,y,z),2.28,metal,C(42,89,98))
	case.CanCollide,case.CanQuery=true,true
	for _,x in {-12.74,-11.14,-9.52,-7.9,-6.62} do
		pipe(motor,"Machined case flange",V(x-.092,y,z),V(x+.092,y,z),2.60,metal,steel)
		for bolt=0,7 do
			local angle=bolt*math.pi/4
			local by,bz=y+math.cos(angle)*1.17,z+math.sin(angle)*1.17
			pipe(motor,"Flange captive bolt",V(x+.087,by,bz),V(x+.14,by,bz),.13,metal,ivory)
		end
	end
	pipe(motor,"Reduction bearing",V(-6.73,y,z),V(-6.14,y,z),1.56,metal,dark)
	pipe(motor,"Drive cap",V(-6.18,y,z),V(-5.97,y,z),1.17,metal,amber)
	for _,x in {-12.15,-10.5,-8.86,-7.28} do
		local indicator=box(motor,"Drive running indicator",x,-2.47,20.29,V(.70,.10,.12),Enum.Material.Neon,cyan)
		indicator:SetAttribute("DriveRunningIndicator",true)
	end
	for i=1,2 do
		local color,material=if i==1 then C(173,97,56) else C(47,126,142),if i==1 then wear else metal
		local x,yLine=-12.34+i*.75,1.65+i*.62
		pipe(motor,"Machinery coolant header",V(x,yLine,17.98),V(x,yLine,33.25),.60,material,color)
		for _,p in {18.2,20.6,26.6,32.95} do
			pipe(motor,"Union at service trunk",V(x,yLine,p-.10),V(x,yLine,p+.10),.83,metal,steel)
		end
		pipe(motor,"Supply drop",V(x,yLine,19.3),V(x,-1.63,19.3),.35,material,color)
		pipe(motor,"Bulkhead pipe gland",V(x,yLine,17.85),V(x,yLine,18.18),1.07,metal,dark)
	end
	for _,side in {-1,1} do
		for _,at in {-48,-35,-21,-8,12,21,31} do
			local x=side*14.30
			box(overlay,"External shell doubler",x,-3.67,at,V(.25,.66,2.08),wear,C(47,73,78))
			for _,zOffset in {-.73,.73} do
				pipe(overlay,"Shell fastening stud",V(x,-3.67,at+zOffset),V(x+side*.19,-3.67,at+zOffset),
					.21,metal,steel)
			end
		end
		local stencil=box(overlay,"Kestrel hull identifier",side*14.45,2.3,-40,
			V(.08,1.12,5.9),metal,C(40,66,72))
		local sign=Instance.new("SurfaceGui")
		sign.Face=if side<0 then Enum.NormalId.Left else Enum.NormalId.Right
		sign.LightInfluence=.85
		sign.Parent=stencil
		local label=Instance.new("TextLabel")
		label.Size,label.BackgroundTransparency=UDim2.fromScale(1,1),1
		label.Font,label.Text,label.TextColor3,label.TextScaled=Enum.Font.Code,"KESTREL 04",ivory,true
		label.Parent=sign
	end
	overlay.Parent=hull
end

local function shore(world)
	local dock=world:FindFirstChild("Launch dock")
	if dock then
		local materials={
			["Deck pan"]={tread,C(59,78,86)},["Deck rib"]={metal,C(96,119,125)},
			["Batten"]={wear,C(83,111,115)},["Service locker"]={wear,C(51,84,91)},
			["Hydraulic service"]={wear,C(147,84,52)},["Louver"]={metal,dark},
			["Guide stripe"]={metal,amber},["Stand off marking"]={metal,amber},
		}
		for _,p in dock:GetChildren() do
			local palette=materials[p.Name]
			if p:IsA("BasePart") and palette then finish(p,palette[1],palette[2]) end
		end
	end
	local lobby=workspace:FindFirstChild("Lobby bunker")
	local props=lobby and lobby:FindFirstChild("Meshes")
	if props then
		local materials={
			["Dive helmets"]={wear,C(143,107,63)},["Dive tanks"]={metal,C(38,104,115)},
			["Camera rigs"]={metal,C(79,101,114)},["Cameras"]={metal,C(58,81,87)},
			["Gear racks"]={wear,C(65,81,87)},["Amber rails"]={metal,amber},
			["Chairs"]={metal,C(87,105,102)},["Aisle plate"]={tread,C(72,92,101)},
		}
		for _,p in props:GetDescendants() do
			local palette=materials[p.Name]
			if p:IsA("BasePart") and palette then finish(p,palette[1],palette[2]) end
		end
	end
	local ocean=world:FindFirstChild("Ocean")
	local floor=ocean and ocean:FindFirstChild("Trench floor")
	if floor then
		for _,p in floor:GetChildren() do
			if not p:IsA("BasePart") then continue end
			if p.Name=="Abyssal plain" then finish(p,Enum.Material.Sand,C(43,62,68))
			elseif p.Name=="Basalt outcrop" then finish(p,Enum.Material.Basalt,C(35,56,64):Lerp(C(70,91,96),math.clamp(p.Size.Y/31,0,.72)))
			elseif p.Name=="Tube worm" then finish(p,Enum.Material.Slate,C(103,76,62))
			elseif p.Name=="Crown" then finish(p,Enum.Material.Neon,C(128,162,146)) end
		end
	end
end

local function creatureFinish(world)
	local contacts=world:FindFirstChild("Contacts")
	if not contacts then return end
	local squid=contacts:FindFirstChild("GiantSquid")
	if squid then
		for _,p in squid:GetDescendants() do
			if not p:IsA("BasePart") then continue end
			if p.Name=="Sucker rim" or p.Name=="Club sucker" then
				finish(p,Enum.Material.Sandstone,C(123,77,67))
			elseif p.Name=="Mantle chromatophore" then
				finish(p,Enum.Material.Slate,C(80,35,44))
			elseif p.Name=="Terminal fin sail" or p.Name=="Rhomboid fin" then
				finish(p,Enum.Material.Slate,C(50,38,52))
			end
		end
	end
	local angler=contacts:FindFirstChild("Leviathan")
	if angler then
		for _,p in angler:GetDescendants() do
			if p:IsA("MeshPart") and (p.Name:find("Basalt hide",1,true) or p.Name:find("Old fins",1,true)) then
				p.Material=Enum.Material.Slate
			end
		end
	end
	local swarm=contacts:FindFirstChild("HullSwarm")
	if swarm then
		for _,p in swarm:GetDescendants() do
			if p:IsA("BasePart") and p.Name=="Shell" then p.Material=Enum.Material.Limestone end
		end
	end
end

function Art.install(world)
	hullArt(world)
	stations(world)
	shore(world)
	creatureFinish(world)
	require(script.Parent:WaitForChild("DiveCabinArt"))(world)
end

return Art
