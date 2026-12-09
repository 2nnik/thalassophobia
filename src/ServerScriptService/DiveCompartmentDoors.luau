local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local V=Vector3.new
local C=Color3.fromRGB
local Doors={}

-- Local coordinates match the existing floor and keep the EVA hatch and stations clear.
local passages={
	{"Observation bridge",-33,-2.35,"CREW BERTHS","OBSERVATION BRIDGE"},
	{"Crew berths",-23,2.35,"CREW MESS","CREW BERTHS"},
	{"Mess and dive lock",-12,-2.35,"DIVE LOCK","CREW MESS"},
	{"Drive hall",12,2.35,"DRIVE HALL / WET LAB","DIVE LOCK"},
}
local gap=7.2
local floor=-4.82
local leafHeight=7.35

function Doors.install(world)
	local hull=world:WaitForChild("Pressure hull • Survey refit")
	if hull:FindFirstChild("Kestrel pressure doors") then return end
	local frame=world.ShipEnvelope.CFrame
	local room=Instance.new("Folder")
	room.Name="Kestrel pressure doors"
	local function plate(parent,name,x,y,z,width,height,depth,color,material)
		local p=Instance.new("Part")
		p.Name,p.Size,p.CFrame=name,V(width,height,depth),frame*CFrame.new(x,y,z)
		p.Material,p.Color=material or Enum.Material.Metal,color
		p.Anchored,p.CanTouch,p.CastShadow=true,false,true
		p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
		p.Parent=parent
		return p
	end
	local steel,gasket,trim=C(47,67,72),C(19,29,31),C(115,142,144)
	for _,info in passages do
		local name,z,x=info[1],info[2],info[3]
		local gate=Instance.new("Model")
		gate.Name=name
		gate.Parent=room
		local lintel=plate(gate,"Pressure header",x,3.9,z,gap+1.2,2.75,1.12,steel)
		local indicator=plate(gate,"Door status",x,3.37,z,gap+.52,.13,1.2,C(211,144,66),Enum.Material.Neon)
		indicator.CanCollide,indicator.CanQuery=false,false
		for _,side in {-1,1} do
			local edge=x+side*gap*.5
			local outer=side*14.32
			plate(gate,"Opaque pressure bulkhead",(edge+outer)*.5,.13,z,math.abs(outer-edge)+.1,9.9,.81,steel)
			plate(gate,"Rebated jamb",edge+side*.18,floor+leafHeight*.5,z,.39,leafHeight,1.16,trim)
			local leafName=if side<0 then "Port leaf" else "Starboard leaf"
			local leaf=plate(gate,leafName,x+side*gap*.25,floor+leafHeight*.5,z,gap*.5+.03,leafHeight,.48,gasket)
			leaf.Massless=true
			local guide=Instance.new("Weld")
			guide.Name="Slide"
			guide.Part0,guide.Part1=lintel,leaf
			guide.C0=lintel.CFrame:ToObjectSpace(leaf.CFrame)
			guide.Parent=leaf
			leaf.Anchored=false
			for _,face in {-1,1} do
				local inset=plate(leaf,"Pressed steel panel",x+side*gap*.25,-.9,z+face*.254,2.91,6.1,.075,steel)
				local pull=plate(leaf,"Recessed grab",x+side*(gap*.25-1.05),-.55,z+face*.314,.14,.88,.12,trim)
				for _,fitting in {inset,pull} do
					fitting.Anchored,fitting.CanCollide,fitting.CanQuery,fitting.Massless=false,false,false,true
					local mount=Instance.new("WeldConstraint")
					mount.Part0,mount.Part1=leaf,fitting
					mount.Parent=fitting
				end
			end
		end
		for _,side in {-1,1} do
			local face=Instance.new("SurfaceGui")
			face.Name="Compartment plaque"
			face.Face=if side<0 then Enum.NormalId.Front else Enum.NormalId.Back
			face.SizingMode,face.PixelsPerStud=Enum.SurfaceGuiSizingMode.PixelsPerStud,42
			face.LightInfluence=.35
			face.Parent=lintel
			local label=Instance.new("TextLabel")
			label.BackgroundTransparency=1
			label.Size,label.Position=UDim2.fromScale(.94,.45),UDim2.fromScale(.03,.12)
			label.Font,label.TextScaled,label.TextColor3=Enum.Font.Code,true,C(188,211,209)
			label.Text=if side<0 then info[4] else info[5]
			label.Parent=face
		end
	end
	for _,spec in {
		{-47,5.3,8.5,C(147,211,225)}, {-27,3,4.6,C(234,189,132)},
		{-17,3.8,6.4,C(255,177,103)}, {-3,4.2,6.9,C(182,222,203)},
		{19,6.1,9.1,C(151,206,215)}, {32,3.8,5.8,C(180,220,216)},
	} do
		for _,side in {-1,1} do
			local x,z=side*spec[2],spec[1]
			local tray=plate(room,"Recessed service tray",x,4.24,z,1.14,.48,spec[3],gasket)
			tray.CanCollide,tray.CanQuery=false,false
			local lens=plate(room,"Work lamp",x,3.96,z,.37,.1,spec[3]-.45,spec[4],Enum.Material.Neon)
			lens.CanCollide,lens.CanQuery=false,false
			local light=Instance.new("SurfaceLight")
			light.Face,light.Color,light.Range,light.Angle=Enum.NormalId.Bottom,spec[4],11,100
			light.Brightness,light.Shadows=.7,true
			light:SetAttribute("OutputScale",.7)
			light.Parent=lens
		end
	end
	room.Parent=hull
end

function Doors.start(world)
	local hull=world["Pressure hull • Survey refit"]
	local gates=hull["Kestrel pressure doors"]
	local envelope=world.ShipEnvelope
	local doors={}
	for _,info in passages do
		local model=gates[info[1]]
		local port,starboard=model["Port leaf"],model["Starboard leaf"]
		doors[#doors+1]={x=info[3],z=info[2],open=0,hold=0,led=model["Door status"],
			leaves={port,starboard},closed={port.Slide.C0,starboard.Slide.C0}}
	end
	RunService.Heartbeat:Connect(function(dt)
		local positions={}
		for _,player in Players:GetPlayers() do
			local body=player.Character
			local root=body and body:FindFirstChild("HumanoidRootPart")
			if root then
				local p=envelope.CFrame:PointToObjectSpace(root.Position)
				if math.abs(p.X)<13 and p.Y>-5.25 and p.Y<4.2 and p.Z>-41 and p.Z<20 then
					positions[#positions+1]=p
				end
			end
		end
		for _,door in doors do
			door.hold=math.max(0,door.hold-dt)
			for _,p in positions do
				if math.abs(p.X-door.x)<5.2 and math.abs(p.Z-door.z)<5.7 then
					door.hold=1.15
					break
				end
			end
			local opening=door.hold>0
			local old=door.open
			door.open=math.clamp(old+dt*(if opening then 3.3 else -1.8),0,1)
			if door.open==old then continue end
			local travel=gap*.5*door.open
			for i,leaf in door.leaves do
				leaf.Slide.C0=door.closed[i]*CFrame.new(if i==1 then -travel else travel,0,0)
				leaf.CanCollide,leaf.CanQuery=door.open<.02,door.open<.02
			end
			door.led.Color=if opening then C(93,201,173) else C(211,144,66)
		end
	end)
end

return Doors
